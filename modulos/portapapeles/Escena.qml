import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.nucleo
import "clases.js" as Clases

// El portapapeles con la forma del menu de aplicaciones (la seleccion de canciones de osu!): a la
// derecha lo copiado, a la izquierda lo elegido completo (Vista) y abajo que hacer con ello. Las clases
// (texto, enlaces, imagenes...) salen en la barra de arriba. Todo en unidades de osu! (810 de alto).
PanelWindow {
    id: ventana

    property var datos
    screen: datos.pantalla
    anchors { top: true; bottom: true; left: true; right: true }
    readonly property int franja: Paneles.hayBarra ? Tema.altoBarra(datos.pantalla) : 0
    margins.top: franja
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: saliendo || tapada ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "escritorio-portapapeles"
    property bool saliendo: false       // lo pone Lanzador al cerrar
    // Con los ajustes encima se corre un poco (SIDE_OVERLAY_OFFSET_RATIO).
    readonly property bool tapada: Paneles.tapado("portapapeles")
    onTapadaChanged: if (!tapada) enfocar()
    property real corre: tapada ? 28.5 * u : 0
    Behavior on corre { NumberAnimation { duration: Movimiento.ms(1000); easing.type: Easing.OutExpo } }
    mask: saliendo ? sinRaton : null
    Region { id: sinRaton }
    // Lo de atras, borroso como el fondo de la seleccion de canciones de osu!. Lo hace niri.
    BackgroundEffect.blurRegion: saliendo || Preferencias.leer("portapapeles.difuminado", true) !== true ? null : completa
    Region { id: completa; width: ventana.width; height: ventana.height }
    Resorte {
        id: presencia
        inicio: 0
        meta: ventana.saliendo ? 0 : 1
        dura: ventana.saliendo ? 600 : 300
    }

    readonly property real u: (height + franja) / 810
    readonly property real anchoU: width / u
    readonly property real colIzq: Math.min(700, anchoU / 2)
    readonly property real colDer: Math.min(698, anchoU * 0.485)

    // ---- que se ve
    property string clase: ""           // "" = todo
    property bool soloFijas: false
    readonly property string busca: Clases.plano(buscador.texto).trim()
    readonly property var lista: datos.cosas.filter(c => (clase === "" || c.clase === clase)
        && (!soloFijas || datos.fijas.includes(c.clave))
        && (busca === "" || (c.tipo === "texto" && Clases.plano(c.texto).includes(busca))))
    readonly property var modos: [{ v: "", i: "󰅌", t: "Todo" }].concat(Object.keys(Clases.CLASES).map(k => ({ v: k, i: Clases.CLASES[k].icono, t: Clases.CLASES[k].varias })))
    onModosChanged: Paneles.modos = modos
    onClaseChanged: Paneles.modo = clase
    onSaliendoChanged: Paneles.bajoBarra = !saliendo
    Connections { target: Paneles; function onModoElegido(x) { ventana.clase = x; buscador.enfocar(); } }

    function enfocar() { buscador.enfocar(); }

    // ---- la elegida
    property string elegida: ""
    property int lugar: 0               // donde iba: si la elegida desaparece, se toma la que quedo ahi
    readonly property int indice: lista.findIndex(c => c.clave === elegida)
    readonly property var cosa: indice >= 0 ? lista[indice] : null
    readonly property bool fija: cosa !== null && datos.fijas.includes(cosa.clave)
    property bool lista0: false         // ya se acomodo al abrir: desde ahi todo se anima
    onIndiceChanged: if (indice >= 0) { lugar = indice; carrusel.centrar(); }
    onListaChanged: Qt.callLater(acomodar)
    onBuscaChanged: elegir(0)
    function acomodar() { if (indice < 0) elegir(lugar); }
    function elegir(i) { elegida = lista[Math.max(0, Math.min(lista.length - 1, i))]?.clave ?? ""; seguro = false; }
    function escribir(t) { buscador.texto = t; }
    function mover(n) { elegir(indice + n); }
    // Un clic elige; otro en la misma (o doble clic) la copia, igual que en el menu.
    property double ultimoClic: 0
    function tocar(c) {
        if (c.clave === elegida || Date.now() - ultimoClic < 400) { copiar(); return; }
        ultimoClic = Date.now();
        elegida = c.clave;
        buscador.enfocar();
    }
    function copiar() { if (cosa && !saliendo) datos.copiar(cosa); }
    function borrar(c) { if (c) datos.borrar(c); buscador.enfocar(); }
    function fijar() { if (cosa) datos.fijar(cosa); buscador.enfocar(); }
    // Borrar todo pide un segundo clic.
    property bool seguro: false
    Timer { running: ventana.seguro; interval: 3000; onTriggered: ventana.seguro = false }
    function limpiar() { if (seguro) { seguro = false; datos.limpiar(); } else seguro = true; buscador.enfocar(); }

    property double ahora: Date.now()
    Timer { running: true; repeat: true; interval: 30000; onTriggered: ventana.ahora = Date.now() }

    Component.onCompleted: {
        Paneles.modos = modos;
        Paneles.modo = clase;
        Paneles.bajoBarra = true;
        elegir(0);
        buscador.enfocar();
    }
    Component.onDestruction: if (Paneles.activo === "" || Paneles.activo === "portapapeles") Paneles.bajoBarra = false

    Rectangle {
        anchors.fill: parent
        opacity: Math.max(0, Math.min(1, presencia.valor))
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Tema.velar(0.6, "portapapeles.sombra") }
            GradientStop { position: 0.5; color: Tema.velar(0.45, "portapapeles.sombra") }
            GradientStop { position: 1; color: Tema.velar(0.6, "portapapeles.sombra") }
        }
        MouseArea { anchors.fill: parent; onClicked: if (Date.now() - ventana.ultimoClic > 400) ventana.datos.cerrar() }
    }

    FocusScope {
        width: ventana.anchoU
        height: 810
        y: ventana.franja > 0 ? -40 * ventana.u : 0
        x: ventana.corre
        scale: ventana.u
        transformOrigin: Item.TopLeft
        focus: true
        opacity: ventana.saliendo ? Math.pow(Math.max(0, 1 - 2 * presencia.avance), 5) : 1      // 300 ms; las cunas siguen, 600

        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier;
            e.accepted = true;
            if (e.key === Qt.Key_Escape) { if (buscador.texto !== "") buscador.texto = ""; else ventana.datos.cerrar(); }
            else if (e.key === Qt.Key_Down || ctrl && e.key === Qt.Key_J) ventana.mover(1);
            else if (e.key === Qt.Key_Up || ctrl && e.key === Qt.Key_K) ventana.mover(-1);
            else if (e.key === Qt.Key_PageDown) ventana.mover(6);
            else if (e.key === Qt.Key_PageUp) ventana.mover(-6);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) ventana.copiar();
            else if (e.key === Qt.Key_F1) ventana.fijar();
            else if (e.key === Qt.Key_F2 || e.key === Qt.Key_Delete) ventana.borrar(ventana.cosa);
            else e.accepted = false;
        }

        // ---- derecha: lo copiado
        Item {
            id: carrusel
            anchors.right: parent.right
            width: ventana.colDer
            height: 810
            transform: Translate { x: ventana.saliendo ? 150 * (1 - presencia.valor) : 0 }
            // Como en el menu y en osu!: se enciman 3 px; la elegida deja 6 arriba y abajo.
            readonly property int paso: 69
            function lugarDe(i) { const e = ventana.indice; return i * paso + (e > 0 && i >= e ? 9 : 0) + (e >= 0 && i > e ? 9 : 0); }
            // La elegida queda a la misma altura que en el menu.
            function centrar() { rec.meta = rec.sujetar(lugarDe(ventana.indice) + 36 - height * 0.525); }
            Component.onCompleted: { centrar(); Qt.callLater(() => ventana.lista0 = true); }
            Recorrido {
                id: rec
                minimo: -carrusel.height * 0.66
                maximo: Math.max(minimo + 1, carrusel.lugarDe(ventana.lista.length - 1) + 72 - carrusel.height * 0.34)
                animar: ventana.lista0
                porMuesca: 210
                finura: 2
            }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: r => rec.rueda(r) }

            Salientes { id: salientes; lista: ventana.lista }
            Repeater {
                id: tarjetas
                model: ScriptModel { values: salientes.mostradas; objectProp: "clave" }
                Item {
                    id: fila
                    required property var modelData
                    required property int index
                    readonly property bool elegida: modelData.clave === ventana.elegida
                    readonly property var clase: Clases.de(modelData)
                    property bool viva: false
                    Traslado { id: viaje; fuera: fila.index >= ventana.lista.length }
                    readonly property real sitio: lugar + viaje.desde
                    property real ultimo: 0
                    onSitioChanged: if (!viaje.fuera) ultimo = sitio
                    property real lugar: viaje.fuera ? ultimo : carrusel.lugarDe(fila.index)
                    Behavior on lugar { enabled: fila.viva && ventana.lista0; NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutExpo } }
                    property real adentro: fila.elegida ? 55 : 155
                    Behavior on adentro { enabled: fila.viva && ventana.lista0; NumberAnimation { duration: Movimiento.ms(400); easing.type: Easing.OutQuint } }
                    y: sitio - rec.valor
                    opacity: viaje.opacidad
                    enabled: !viaje.fuera
                    x: adentro + viaje.corrida + Clases.curva(Math.max(0, Math.min(carrusel.height, y + 36)), carrusel.height)
                    width: carrusel.width - x + 12
                    height: 72
                    visible: y + height > 60 && y < carrusel.height - 30
                    z: viaje.fuera ? -1000 : -Math.abs(carrusel.lugarDe(index) - carrusel.lugarDe(ventana.indice)) / carrusel.height      // la mas cercana a la elegida, al frente
                    Component.onCompleted: {
                        viva = true;
                        const arriba = ventana.lista0 ? tarjetas.itemAt(index - 1) : null;
                        viaje.nacer(arriba ? arriba.sitio - lugar : 0);
                    }
                    // Las 150 tarjetas de golpe tardarian: cada una se hace la primera vez que asoma.
                    property bool hecha: false
                    onVisibleChanged: if (visible) hecha = true
                    Loader {
                        active: fila.hecha || fila.visible
                        width: parent.width
                        height: parent.height
                        sourceComponent: TarjetaImagen {
                            activeFocusOnTab: false
                            titulo: Clases.titulo(fila.modelData)
                            subtitulo: Clases.hace(fila.modelData.cuando, ventana.ahora)
                                + (fila.modelData.tipo === "imagen" ? "  ·  " + Clases.peso(fila.modelData.bytes)
                                   : fila.modelData.lineas > 1 ? "  ·  " + fila.modelData.lineas + " líneas" : "")
                            imagen: fila.modelData.tipo === "imagen" ? "file://" + fila.modelData.archivo : ""
                            // Como las apps: de fondo, su mancha de color; al lado, la imagen chica y nitida.
                            difuminar: true
                            icono: fila.modelData.clase === "svg" ? "file://" + fila.modelData.archivo : imagen
                            altoDibujo: 58
                            glifo: icono !== "" ? "" : fila.clase.icono
                            marca: ventana.datos.fijas.includes(fila.modelData.clave) ? "󰐃" : ""
                            insignia: fila.clase.nombre
                            // Un color copiado se muestra con su propio color.
                            tono: fila.modelData.clase === "color" ? fila.modelData.texto.trim() : Tema[fila.clase.tono]
                            elegida: fila.elegida
                            onPulsada: ventana.tocar(fila.modelData)
                            Asa { dueno: Paneles; datos: () => ventana.datos.paraLlevar(fila.modelData); foto: 0.6 }
                        }
                    }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.MiddleButton; onClicked: ventana.borrar(fila.modelData) }
                }
            }
            Letra {
                visible: ventana.lista.length === 0
                anchors.centerIn: parent
                text: ventana.datos.cosas.length === 0 ? "Todavía no has copiado nada" : ventana.soloFijas && ventana.busca === "" ? "Nada fijado aquí" : "Nada coincide"
                osu: 22
                peso: Font.DemiBold
                tono: Tema.contenido
            }
        }

        // ---- arriba a la derecha: buscar
        Item {
            id: filtros
            readonly property real k: Tema.inclinacion
            readonly property real ancho: ventana.colDer - 45
            function izqEn(y) { return width + 7 - ancho - k * y; }
            width: parent.width
            height: 146
            transform: Translate { x: entra.corrida + (ventana.saliendo ? 150 * (1 - presencia.valor) : 0) }
            opacity: entra.opacidad
            Llegada { id: entra; distancia: 150; dura: 600 }
            Component.onCompleted: entra.entrar(0)
            Cuna { volteada: true; y: -12; height: parent.height + 12; x: filtros.izqEn(y + height / 2) - 3; width: filtros.ancho + 60 }
            MouseArea { x: filtros.izqEn(73); width: parent.width; height: parent.height; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton }
            Buscador {
                id: buscador
                x: filtros.izqEn(y + height / 2)
                y: 47
                width: filtros.ancho
                height: 54
                conBorde: false
                pista: "buscar en lo copiado…"
                detalle: ventana.lista.length === 1 ? "1 guardada" : ventana.lista.length + " guardadas"
                onAceptado: ventana.copiar()
            }
            Row {
                y: 108
                x: filtros.izqEn(y + 15)
                spacing: 6
                Selector {
                    titulo: "Mostrar"
                    implicitHeight: 30
                    anchoTotal: 230
                    escala: ventana.u
                    opciones: ventana.modos.map(m => ({ valor: m.v, texto: m.t }))
                    valor: ventana.clase
                    onElegido: x => { ventana.clase = x; buscador.enfocar(); }
                }
                Boton {
                    height: 30
                    texto: "Solo fijadas"
                    alternable: true
                    marcado: ventana.soloFijas
                    activeFocusOnTab: false
                    onPulsado: { ventana.soloFijas = !ventana.soloFijas; buscador.enfocar(); }
                }
            }
        }

        // ---- izquierda: lo elegido completo
        Vista {
            v: ventana
            width: parent.width / 2
            height: 760
            transform: Translate { x: ventana.saliendo ? -150 * (1 - presencia.valor) : 0 }
        }

        // ---- pie
        Item {
            id: pie
            y: 760
            width: parent.width
            height: 50
            transform: Translate { y: sube.corrida }
            Llegada { id: sube; distancia: 50; dura: 500 }
            Component.onCompleted: sube.entrar(0)
            Rectangle { anchors.fill: parent; color: Tema.fondo }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            BotonVolver { x: 19.5; y: -11.5; activeFocusOnTab: false; onPulsado: ventana.datos.cerrar() }
            Row {
                x: 304
                y: -15
                spacing: 7
                BotonPie { texto: ventana.fija ? "Soltar" : "Fijar"; icono: "󰐃"; tono: "#b2ff66"; activeFocusOnTab: false; activo: ventana.fija; onPulsado: ventana.fijar() }
                BotonPie { texto: "Borrar"; icono: "󰆴"; tono: "#66ccff"; activeFocusOnTab: false; onPulsado: ventana.borrar(ventana.cosa) }
                BotonPie { texto: ventana.seguro ? "¿Seguro?" : "Borrar todo"; icono: "󰎟"; tono: "#ff6666"; activeFocusOnTab: false; activo: ventana.seguro; onPulsado: ventana.limpiar() }
            }
            Logo {
                lado: 187
                x: parent.width - 76.5 - lado / 2
                y: 14 - lado / 2
                onPulsado: ventana.copiar()
            }
        }
    }
}
