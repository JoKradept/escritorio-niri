import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Barra lateral de alto completo que entra desde la izquierda, como la configuracion de osu!.
// Va dentro de un Lanzador, igual que Panel:
//   Lateral { pantalla: lanzador.pantalla; titulo: "Audio"; onCerrar: lanzador.cerrar(); Apartado { ... } }
// A la izquierda lleva el indice de sus Apartados (los `parte: true` van metidos): un clic va a la seccion, y la rayita sigue a la
// que tiene el raton encima. Si sus Bloques traen `grupo`, cada grupo lleva su letrero y las subsecciones solo salen en la activa.
// Arriba, un buscador que filtra los controles por su etiqueta. Con `conVolver` lleva abajo el boton Atras (senal `volver`). Si no cabe, se desplaza.
PanelWindow {
    id: lateral

    property var pantalla
    property string titulo: ""
    property alias busca: buscador.texto
    property int ancho: 480             // del contenido, sin el indice
    property int anchoIndice: 212
    // Pantallas angostas: sin el indice si no cabe junto a las opciones, y las opciones tan anchas
    // como quepan.
    readonly property int indiceReal: width >= anchoIndice + 360 + 60 ? anchoIndice : 0
    readonly property int anchoReal: Math.min(ancho, width - indiceReal - 40)
    property color tonoIndice: Tema.morado
    // Los Apartados puestos directo y los que vienen dentro de un Bloque cargado (ver Secciones).
    readonly property var bloques: Array.from(cuerpo.children).filter(h => h.item && h.item.lateral !== undefined).map(h => h.item)
    readonly property var apartados: Array.from(cuerpo.children)
        .reduce((todos, h) => todos.concat(h.item ? Array.from(h.item.children) : [h]), []).filter(h => h.esApartado === true && h.disponible)
    readonly property bool conGrupos: bloques.some(b => b.grupo !== "")
    // El indice: los Apartados cargados y, en su lugar, un renglon por cada bloque que falta cargar.
    property var secciones: []          // como Secciones.lista; vacio: solo lo cargado
    signal pedir(string nombre)         // clic en un bloque sin cargar
    readonly property var indice: secciones.length === 0 ? apartados : secciones.reduce((todos, s) => {
        const b = bloques.find(b => b.nombre === s.nombre);
        return todos.concat(b ? apartados.filter(a => Array.from(b.children).includes(a))
                              : s.titulo !== "" ? [{ ausente: true, nombre: s.nombre, grupo: s.grupo, titulo: s.titulo, icono: s.icono }] : []);
    }, [])
    function grupoDe(x) { return x.ausente ? x.grupo : bloqueDe(x)?.grupo ?? ""; }
    function bloqueDe(a) { return bloques.find(b => Array.from(b.children).includes(a)) ?? null; }
    readonly property var bloqueActivo: bloques.find(b => Array.from(b.children).includes(seccion)) ?? null
    // Lleva al primer Apartado de un bloque, sin animacion si `deGolpe`.
    function irABloque(nombre, deGolpe) {
        const b = bloques.find(b => b.nombre === nombre);
        const a = b ? apartados.find(a => Array.from(b.children).includes(a)) : apartados[0];
        if (!a) return;
        ir(a);
        if (deGolpe) rec.saltar(rec.meta);
        ancla = a;
    }
    // Lo que llega tarde (listas, datos del equipo) cambia las alturas: se sigue el destino hasta que uno desplaza.
    property var ancla: null
    onBuscaChanged: ancla = null
    readonly property real sitio: rec.meta      // cuanto va desplazado
    function irASitio(y) { rec.saltar(rec.sujetar(y)); }
    readonly property var marcables: apartados.filter(a => !a.soloTitulo && a.coincide)
    property var seccion: null
    // Al buscar, si la activa se escondio, pasa a la primera que quede.
    onMarcablesChanged: if (!marcables.includes(seccion)) seccion = marcables[0] ?? null
    function alto(a) { return a.mapToItem(columna, 0, 0).y; }
    function ir(a) {
        const i = apartados.indexOf(a);
        ancla = null;
        rec.meta = i === 0 ? 0 : rec.sujetar(alto(a));
        // Un encabezado sin controles lleva a su primera subseccion.
        seccion = a.soloTitulo ? apartados.slice(i + 1).find(b => !b.soloTitulo) ?? seccion : a;
    }
    property bool conVolver: false
    property bool saliendo: false       // lo pone Lanzador al cerrar
    readonly property bool desborda: rec.maximo > 0
    default property alias contenido: cuerpo.data
    signal cerrar
    signal volver

    screen: pantalla
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-" + titulo.toLowerCase()
    WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: saliendo ? sinRaton : null
    Region { id: sinRaton }

    Resorte {
        id: entra
        inicio: 0
        meta: lateral.saliendo ? 0 : 1
        respuesta: lateral.saliendo ? 0.14 : 0.22
        freno: 1
    }

    Rectangle {
        anchors.fill: parent
        color: Tema.velar(0.5, "ajustes.sombra")
        opacity: Math.max(0, Math.min(1, entra.valor))
        MouseArea { anchors.fill: parent; onClicked: lateral.cerrar() }
    }

    // Son dos barras: el indice y, detras, la de opciones. Se mueven a la vez y tardan lo mismo, pero
    // cada una sale de fuera de la pantalla: la de opciones recorre mas y va mas rapido.
    Item {
        id: hoja
        width: lateral.indiceReal + lateral.anchoReal
        height: parent.height
        focus: true
        readonly property bool raizFoco: true       // aqui regresan el foco los controles
        // Escribir siempre va al buscador, menos mientras se usa otro control.
        onActiveFocusChanged: if (activeFocus) buscador.enfocar()
        Component.onCompleted: buscador.enfocar()
        Keys.onEscapePressed: buscador.texto !== "" ? buscador.texto = "" : lateral.cerrar()
        MouseArea {
            anchors.fill: parent
            onPressed: hoja.forceActiveFocus()
            // Al desplazar no
            // se elige seccion: queda activa la que pasa por debajo del raton (`encima`).
            onWheel: r => { if (r.x > lateral.indiceReal) { lateral.ancla = null; rec.rueda(r); } else recIndice.rueda(r); }
        }

        Rectangle {
            id: opciones
            width: lateral.anchoReal
            height: parent.height
            x: lateral.indiceReal - (lateral.indiceReal + width) * (1 - entra.valor)
            color: Tema.fondo

            Flickable {
                id: vista
                anchors.fill: parent
                anchors.topMargin: franja.height
                anchors.bottomMargin: pies.height
                contentHeight: columna.implicitHeight
                contentY: rec.valor
                interactive: false
                clip: true
                Recorrido { id: rec; respuesta: 0.24; maximo: Math.max(0, vista.contentHeight - vista.height); onMaximoChanged: if (meta > maximo) meta = maximo }

                ColumnLayout {
                    id: columna
                    width: vista.width
                    onHeightChanged: if (lateral.ancla) sigueAncla.restart()
                    // Un cuadro despues: aqui las posiciones de los hijos todavia son las de antes.
                    Timer { id: sigueAncla; interval: 16; onTriggered: if (lateral.ancla) rec.saltar(lateral.apartados[0] === lateral.ancla ? 0 : rec.sujetar(lateral.alto(lateral.ancla))) }
                    spacing: 0

                    ColumnLayout { id: cuerpo; visible: lateral.marcables.length > 0; Layout.fillWidth: true; spacing: 0 }
                    Texto { visible: lateral.marcables.length === 0; Layout.margins: 24; text: "Nada coincide con «" + buscador.texto + "»"; tipo: "etiqueta" }
                }
            }
            // Buscador fijo arriba: el contenido pasa por debajo.
            Rectangle {
                id: franja
                width: parent.width
                height: 56
                color: Tema.fondoAlto
                Buscador {
                    id: buscador
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    plano: true
                    pista: "escribe para buscar"
                    onTextoChanged: rec.meta = 0
                    onAceptado: { for (const b of lateral.bloques) b.aceptar(); }
                }
            }
            // Lo que algun bloque deja fijo abajo (p. ej. "¿Conservar estos cambios?").
            Rectangle {
                id: pies
                anchors.bottom: parent.bottom
                width: parent.width
                height: columnaPies.implicitHeight
                color: Tema.fondoAlto
                ColumnLayout {
                    id: columnaPies
                    width: parent.width
                    spacing: 0
                    Repeater {
                        model: lateral.bloques.filter(b => b.pie !== null)
                        Loader { required property var modelData; Layout.fillWidth: true; sourceComponent: modelData.pie }
                    }
                }
            }
            BarraScroll {
                visible: lateral.desborda
                inclinacion: 0
                x: parent.width - width - 6
                width: 8
                y: franja.height + 8
                height: vista.height - 16
                avance: rec.maximo > 0 ? rec.valor / rec.maximo : 0
                parte: vista.height / Math.max(1, vista.contentHeight)
            }
        }

        // Indice (en pantallas angostas no va)
        Rectangle {
            visible: lateral.indiceReal > 0
            width: lateral.indiceReal
            height: parent.height
            x: -width * (1 - entra.valor)
            color: Tema.fondoAlto

            Rectangle {
                id: rayita
                readonly property Item junto: renglones.count > 0 ? renglones.itemAt(lateral.indice.indexOf(lateral.seccion)) : null
                visible: junto !== null
                x: mete.valor
                y: vistaIndice.y - recIndice.valor + raya.valor - height / 2
                width: 4
                height: 24
                radius: 2
                color: Qt.lighter(lateral.tonoIndice, 1.2)
                Resorte { id: raya; meta: rayita.junto ? rayita.junto.y + rayita.junto.cabeza + (rayita.junto.height - rayita.junto.cabeza) / 2 : 28; tipo: "agil"; respuesta: 0.17 }
                Resorte { id: mete; meta: rayita.junto && rayita.junto.modelData.parte === true ? 40 : 14; tipo: "agil"; respuesta: 0.17 }
            }
            Flickable {
                id: vistaIndice
                y: 8
                width: parent.width
                height: parent.height - y - (lateral.conVolver ? 78 : 8)
                contentHeight: lista.height
                contentY: recIndice.valor
                interactive: false
                clip: true
                Recorrido { id: recIndice; respuesta: 0.24; maximo: Math.max(0, lista.height - vistaIndice.height); onMaximoChanged: if (meta > maximo) meta = maximo }
                // La activa siempre a la vista.
                Connections {
                    target: rayita
                    function onJuntoChanged() {
                        const j = rayita.junto;
                        if (!j) return;
                        if (j.y - 40 < recIndice.meta) recIndice.meta = recIndice.sujetar(j.y - 40);
                        else if (j.y + j.height + 60 > recIndice.meta + vistaIndice.height) recIndice.meta = recIndice.sujetar(j.y + j.height + 60 - vistaIndice.height);
                    }
                }
            Column {
                id: lista
                width: parent.width
                Repeater {
                    id: renglones
                    model: lateral.indice
                    Item {
                        id: renglon
                        required property var modelData
                        readonly property bool elegido: modelData === lateral.seccion
                        required property int index
                        readonly property real mete: modelData.parte === true ? 28 : 0
                        readonly property var suya: modelData.ausente ? null : modelData      // el Apartado
                        readonly property var suBloque: suya ? lateral.bloqueDe(suya) : null
                        readonly property string grupo: lateral.grupoDe(modelData)
                        readonly property bool primero: lateral.conGrupos && !modelData.parte && (index === 0 || lateral.grupoDe(lateral.indice[index - 1]) !== grupo)
                        readonly property real cabeza: primero ? 34 : 0
                        // Con grupos hay muchas secciones: las partes solo se ven en la que esta activa.
                        readonly property bool aLaVista: !modelData.parte || !lateral.conGrupos || suBloque === lateral.bloqueActivo
                        visible: height > 0.5
                        clip: despliega.running
                        Resorte { id: despliega; meta: renglon.aLaVista ? 1 : 0; tipo: "agil" }
                        width: lista.width
                        enabled: suya ? suya.coincide : true
                        opacity: enabled ? 1 : 0.35
                        Behavior on opacity { Fundido {} }
                        height: cabeza + (modelData.parte ? (lateral.conGrupos ? 36 : 44) : lateral.conGrupos ? 46 : 56) * Math.max(0, despliega.valor)
                        property color color: elegido ? Tema.texto : area.containsMouse ? Qt.lighter(lateral.tonoIndice, 1.55) : Qt.tint(lateral.tonoIndice, Tema.alfa(Tema.textoSuave, 0.55))
                        Behavior on color { Tinte {} }
                        Texto {
                            visible: renglon.primero
                            x: 24; y: 12
                            text: (Secciones.grupos.find(g => g.v === renglon.grupo)?.t ?? "").toUpperCase()
                            tipo: "mini"
                            font.weight: Font.Bold
                            font.letterSpacing: 1
                            tono: Tema.textoTenue
                        }
                        Item {
                        id: cuerpoRenglon
                        y: renglon.cabeza
                        width: parent.width
                        height: parent.height - y
                        Rectangle {
                            x: (renglon.modelData.parte === true) ? 30 : 22
                            width: parent.width - x - 14
                            height: parent.height - 6
                            anchors.verticalCenter: parent.verticalCenter
                            radius: 6
                            color: lateral.tonoIndice
                            opacity: area.containsMouse && !renglon.elegido ? 0.18 : 0
                            Behavior on opacity { Fundido {} }
                        }
                        Icono { x: 32 + renglon.mete; anchors.verticalCenter: parent.verticalCenter; text: renglon.modelData.icono; tam: (renglon.modelData.parte === true) ? "normal" : "titulo"; tono: renglon.color }
                        Texto { x: (renglon.modelData.parte === true) ? 88 : 70; width: parent.width - x - 8; anchors.verticalCenter: parent.verticalCenter; text: renglon.modelData.titulo; tipo: (renglon.modelData.parte === true) ? "control" : "opcion"; font.weight: Font.Medium; tono: renglon.color }
                        Apriete { objetivo: cuerpoRenglon; presionado: area.pressed }
                        Suena { target: area; tipo: "button-sidebar" }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: renglon.suya ? lateral.ir(renglon.suya) : lateral.pedir(renglon.modelData.nombre) }
                        }
                        Binding { target: renglon.suya; property: "resaltado"; value: renglon.elegido }
                        Binding { target: renglon.suya; property: "busca"; value: buscador.texto }
                        Connections {
                            target: renglon.suya
                            function onEncimaChanged() { if (renglon.suya.encima && !renglon.suya.soloTitulo) lateral.seccion = renglon.suya; }
                        }
                    }
                }
            }
            }
            BotonVolver {
                visible: lateral.conVolver
                x: 14
                width: parent.width - 28
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 18
                onPulsado: lateral.volver()
            }
        }
    }
}
