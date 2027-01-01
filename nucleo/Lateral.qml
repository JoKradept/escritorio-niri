import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Barra lateral de alto completo que entra desde la izquierda, como la configuracion de osu!.
// Va dentro de un Lanzador, igual que Panel:
//   Lateral { pantalla: lanzador.pantalla; titulo: "Audio"; onCerrar: lanzador.cerrar(); Apartado { ... } }
// A la izquierda lleva el indice de sus Apartados (los `parte: true` van metidos): un clic va a la seccion. La activa es
// la que queda arriba al desplazarse (SectionsContainer de osu!). Si sus Bloques traen `grupo`, cada grupo lleva su letrero y las subsecciones solo salen en la activa.
// Arriba, un buscador que filtra los controles por su etiqueta. Con `conVolver` lleva abajo el boton Atras (senal `volver`). Si no cabe, se desplaza.
PanelWindow {
    id: lateral

    property var pantalla
    property string titulo: ""
    property alias busca: buscador.texto
    property string subtitulo: ""
    property int ancho: 400             // del contenido, sin el indice (PANEL_WIDTH)
    property int anchoIndice: 200       // en osu! es de 170; aqui los nombres son mas largos
    // Pantallas angostas: sin el indice si no cabe junto a las opciones, y las opciones tan anchas
    // como quepan.
    readonly property int indiceReal: width >= anchoIndice + 360 + 60 ? anchoIndice : 0
    readonly property int anchoReal: Math.min(ancho, width - indiceReal - 40)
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
    onBuscaChanged: { ancla = null; clicado = null; }
    readonly property real sitio: rec.meta      // cuanto va desplazado
    function irASitio(y) { rec.saltar(rec.sujetar(y)); }
    readonly property var marcables: apartados.filter(a => !a.soloTitulo && a.coincide)
    property var seccion: null
    property var clicado: null              // la que se eligio a mano: manda hasta que se desplace
    // Al buscar, si la activa se escondio, pasa a la primera que quede.
    onMarcablesChanged: if (!marcables.includes(seccion)) seccion = marcables[0] ?? null
    readonly property int fijo: 47          // lo que mide el buscador
    // Las secciones se paran a un decimo del alto, con la cola de la anterior a la vista.
    readonly property real linea: fijo + (vista.height - fijo) * 0.1
    function alto(a) { return a.mapToItem(columna, 0, 0).y; }
    function destino(a) { return apartados[0] === a ? 0 : rec.sujetar(alto(a) - linea); }
    function elegir() {
        if (clicado && marcables.includes(clicado)) return;
        let s = marcables[0] ?? null;
        if (rec.maximo > 0 && rec.valor >= rec.maximo - 1) s = marcables[marcables.length - 1];
        else if (rec.valor > 0) for (const a of marcables) if (alto(a) - rec.valor <= linea) s = a;
        seccion = s;
    }
    function ir(a) {
        const i = apartados.indexOf(a);
        ancla = null;
        rec.meta = destino(a);
        // Un encabezado sin controles lleva a su primera subseccion.
        seccion = a.soloTitulo ? apartados.slice(i + 1).find(b => !b.soloTitulo) ?? seccion : a;
        clicado = seccion;
    }
    property bool conVolver: false
    property bool saliendo: false       // lo pone Lanzador al cerrar
    readonly property bool desborda: rec.maximo > 0
    default property alias contenido: cuerpo.data
    signal cerrar
    signal volver

    screen: pantalla
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: Paneles.hayBarra ? Tema.altoBarra(pantalla) : 0        // la barra se queda a la vista, como en osu!
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-" + titulo.toLowerCase()
    WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: saliendo ? sinRaton : null
    Region { id: sinRaton }

    // Las dos barras entran y salen igual que en osu! (TRANSITION_LENGTH 600).
    property real e: 0
    property real ve: 0
    ParallelAnimation {
        id: entra
        NumberAnimation { target: lateral; property: "e"; to: lateral.saliendo ? 0 : 1; duration: Movimiento.ms(600); easing.type: Easing.OutQuint }
        NumberAnimation { target: lateral; property: "ve"; to: lateral.saliendo ? 0 : 1; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
    }
    onSaliendoChanged: entra.restart()
    Component.onCompleted: entra.restart()

    Rectangle {
        anchors.fill: parent
        color: Tema.velar(0.5, "ajustes.sombra")
        opacity: lateral.ve
        MouseArea { anchors.fill: parent; onClicked: lateral.cerrar() }
    }

    // Son dos barras: el indice y, detras, la de opciones, que recorre mas.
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
            onWheel: r => { if (r.x > lateral.indiceReal) { lateral.ancla = null; lateral.clicado = null; rec.rueda(r); } else recIndice.rueda(r); }
        }

        Rectangle {
            id: opciones
            width: lateral.anchoReal
            height: parent.height
            x: lateral.indiceReal - (lateral.indiceReal + width) * (1 - lateral.e)
            color: Tema.panel.fondoMedio

            Flickable {
                id: vista
                anchors.fill: parent
                anchors.bottomMargin: pies.height
                contentHeight: columna.implicitHeight
                contentY: rec.valor
                interactive: false
                clip: true
                Recorrido {
                    id: rec
                    maximo: Math.max(0, vista.contentHeight - vista.height)
                    onMaximoChanged: if (meta > maximo) meta = maximo
                    onValorChanged: Qt.callLater(lateral.elegir)
                }
                // El teclado llego a algo que no se ve: se desplaza hasta ahi (lo llama Enfoque).
                function mostrar(it) {
                    const y = it.mapToItem(columna, 0, 0).y;
                    if (y >= rec.meta + lateral.fijo && y + it.height <= rec.meta + height) return;
                    lateral.ancla = null;
                    lateral.clicado = null;
                    rec.meta = rec.sujetar(y - lateral.linea);
                }

                ColumnLayout {
                    id: columna
                    width: vista.width
                    onHeightChanged: if (lateral.ancla) sigueAncla.restart()
                    // Un cuadro despues: aqui las posiciones de los hijos todavia son las de antes.
                    Timer { id: sigueAncla; interval: 16; onTriggered: if (lateral.ancla) rec.saltar(lateral.destino(lateral.ancla)) }
                    spacing: 0

                    // SettingsHeader
                    Column {
                        id: cabecera
                        Layout.leftMargin: 12
                        Layout.topMargin: 18
                        Layout.bottomMargin: 18 + lateral.fijo
                        Letra { text: lateral.titulo.toLowerCase(); osu: 40; peso: Font.Medium }
                        Letra { text: lateral.subtitulo; osu: 18; peso: Font.Medium; tono: Tema.panel.contenido }
                    }
                    ColumnLayout { id: cuerpo; visible: lateral.marcables.length > 0; Layout.fillWidth: true; spacing: 0 }
                    Letra { visible: lateral.marcables.length === 0; Layout.margins: 20; text: "Nada coincide con «" + buscador.texto + "»"; osu: 16; peso: Font.Medium; tono: Tema.panel.contenido }
                }
            }
            // El buscador sube con el encabezado y se queda arriba.
            Item {
                id: franja
                readonly property real alto: cabecera.height + 36
                width: parent.width
                height: lateral.fijo
                y: Math.max(0, alto - rec.valor)
                Rectangle { anchors.fill: parent; color: Tema.panel.fondo; opacity: Math.max(0, Math.min(1, rec.valor / franja.alto)) }
                Buscador {
                    id: buscador
                    x: 12
                    y: 6
                    width: parent.width - 34
                    height: 35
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
                color: Tema.panel.fondo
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
                conRiel: false
                x: parent.width - width
                width: 4
                grosor: 4
                y: lateral.fijo + franja.y + 4
                height: vista.height - y - 4
                avance: rec.maximo > 0 ? rec.valor / rec.maximo : 0
                parte: vista.height / Math.max(1, vista.contentHeight)
            }
        }

        // Indice (en pantallas angostas no va)
        Rectangle {
            visible: lateral.indiceReal > 0
            width: lateral.indiceReal
            height: parent.height
            x: -width * (1 - lateral.e)
            color: Tema.panel.fondo

            Flickable {
                id: vistaIndice
                y: 1
                width: parent.width
                height: parent.height - y - (lateral.conVolver ? 130 : 8)
                contentHeight: lista.height
                contentY: recIndice.valor
                interactive: false
                clip: true
                Recorrido { id: recIndice; maximo: Math.max(0, lista.height - vistaIndice.height); onMaximoChanged: if (meta > maximo) meta = maximo }
                // La activa siempre a la vista.
                Connections {
                    target: lateral
                    function onSeccionChanged() { asoma.restart(); }
                }
                // Cuando las partes de la seccion ya se desplegaron.
                Timer {
                    id: asoma
                    interval: Movimiento.ms(400) + 20
                    onTriggered: {
                        const j = renglones.count > 0 ? renglones.itemAt(lateral.indice.indexOf(lateral.seccion)) : null;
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
                        required property int index
                        readonly property bool elegido: modelData === lateral.seccion
                        readonly property bool parte: modelData.parte === true
                        readonly property real k: parte ? 0.8 : 1
                        readonly property var suya: modelData.ausente ? null : modelData      // el Apartado
                        readonly property var suBloque: suya ? lateral.bloqueDe(suya) : null
                        readonly property string grupo: lateral.grupoDe(modelData)
                        readonly property bool primero: lateral.conGrupos && !parte && (index === 0 || lateral.grupoDe(lateral.indice[index - 1]) !== grupo)
                        readonly property real cabeza: primero ? 30 : 0
                        // Con grupos hay muchas secciones: las partes solo se ven en la que esta activa.
                        readonly property bool aLaVista: !parte || !lateral.conGrupos || suBloque === lateral.bloqueActivo
                        property real abre: aLaVista ? 1 : 0
                        Behavior on abre { NumberAnimation { duration: Movimiento.ms(400); easing.type: Easing.OutQuint } }
                        visible: height > 0.5
                        clip: abre < 1
                        width: lista.width
                        enabled: suya ? suya.coincide : true
                        opacity: enabled ? 1 : 0.35
                        height: (cabeza + 46 * k) * abre
                        Letra {
                            visible: renglon.primero
                            x: 14; y: 12
                            text: (Secciones.grupos.find(g => g.v === renglon.grupo)?.t ?? "").toUpperCase()
                            osu: 12
                            peso: Font.Black
                            tono: Tema.panel.borde
                        }
                        // SidebarIconButton
                        Item {
                            id: cuerpoRenglon
                            x: renglon.parte ? 25 : 5
                            y: renglon.cabeza + 2.5 * renglon.k
                            width: parent.width - x - 5
                            height: 41 * renglon.k
                            property color color: renglon.elegido ? "#ffffff" : area.containsMouse ? Tema.panel.textoSuave : Tema.panel.luz3
                            Behavior on color { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
                            Rectangle {
                                anchors.fill: parent
                                radius: 5
                                color: Tema.panel.orilla
                                opacity: area.containsMouse ? 0.1 : 0
                                Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
                            }
                            Rectangle {
                                x: 9
                                anchors.verticalCenter: parent.verticalCenter
                                width: 4
                                height: renglon.elegido ? 18 : 4
                                Behavior on height { NumberAnimation { duration: Movimiento.ms(500); easing.type: renglon.elegido ? Easing.OutElastic : Easing.OutQuint; easing.period: 0.6 } }
                                radius: 1.5
                                color: Tema.panel.acento
                                opacity: renglon.elegido ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
                            }
                            Icono { x: 32 - width / 2; anchors.verticalCenter: parent.verticalCenter; text: renglon.modelData.icono; font.pixelSize: Math.round(29 * renglon.k); tono: cuerpoRenglon.color }
                            Letra { x: 50; width: parent.width - x - 2; anchors.verticalCenter: parent.verticalCenter; text: renglon.modelData.titulo; osu: 16 * renglon.k; peso: Font.Medium; elide: Text.ElideRight; tono: cuerpoRenglon.color }
                            Apriete { baja: 4000; objetivo: cuerpoRenglon; presionado: area.pressed }
                            Suena { target: area; tipo: "button-sidebar" }
                            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: renglon.suya ? lateral.ir(renglon.suya) : lateral.pedir(renglon.modelData.nombre) }
                        }
                        Binding { target: renglon.suya; property: "resaltado"; value: renglon.elegido }
                        Binding { target: renglon.suya; property: "busca"; value: buscador.texto }
                        Connections { target: renglon.suya; function onElegido() { lateral.ir(renglon.suya); } }
                    }
                }
            }
            }
            // BackButton de SettingsSidebar
            Item {
                id: volver
                visible: lateral.conVolver
                readonly property real inclinacion: 0   // para Enfoque
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 30
                width: 90
                height: 90
                property color color: atras.containsMouse ? Tema.panel.textoSuave : Tema.panel.luz3
                Behavior on color { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
                Rectangle {
                    anchors.fill: parent
                    radius: 5
                    color: Tema.panel.orilla
                    opacity: atras.containsMouse ? 0.1 : 0
                    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 3
                    Icono { anchors.horizontalCenter: parent.horizontalCenter; text: "󰅁"; font.pixelSize: 62; height: 36; tono: volver.color }
                    Letra { anchors.horizontalCenter: parent.horizontalCenter; text: "atrás"; osu: 16; peso: Font.Medium; tono: volver.color }
                }
                Apriete { baja: 4000; objetivo: volver; presionado: atras.pressed }
                Suena { target: atras }
                MouseArea { id: atras; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lateral.volver() }
                activeFocusOnTab: true
                Keys.onPressed: e => Tema.tecla(e, volver, () => lateral.volver())
                Enfoque {}
            }
        }
    }
}
