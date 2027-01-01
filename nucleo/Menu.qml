import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.nucleo

// Menu contextual (OsuContextMenu): caja recta y oscura que aparece en `ancla`; el renglon bajo el raton va en
// negritas. Muestra un menu del sistema (QsMenuHandle), como los de la bandeja:
//   Menu { screen: ...; menu: icono.menu; ancla: x; arriba: y; saliendo: ...; onCerrar: ... }
// Los submenus se abren a un lado (al otro si no caben), al dejar el raton 100 ms en su renglon.
// Teclado: flechas, Enter y Esc. Se va en 330 ms: quien lo cierra espera eso.
// Ocupa toda la pantalla (transparente) para que un clic en cualquier otro lado lo cierre.
PanelWindow {
    id: ventana

    property var menu: null
    property real ancla: 0              // centro del menu, en x
    property real arriba: 0
    property bool saliendo: false
    signal cerrar

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-menu"
    WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: saliendo ? sinRaton : null
    Region { id: sinRaton }

    // El menu y los submenus abiertos. Todos siguen vivos: al soltar uno, sus submenus se borran.
    property var pila: menu ? [menu] : []
    readonly property var nivel: niveles.count > 0 ? niveles.itemAt(pila.length - 1) : null
    function abrir(n, e) { if (pila[n + 1] === e) return; pila = [...pila.slice(0, n + 1), e]; Sonidos.toca("menu-sub-open"); }
    function volver() { if (pila.length > 1) pila = pila.slice(0, -1); else cerrar(); }

    onSaliendoChanged: if (saliendo) Sonidos.toca("menu-close")
    Component.onCompleted: Sonidos.toca("menu-open")

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: ventana.cerrar() }

    Item {
        id: capas
        anchors.fill: parent
        focus: true
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: Movimiento.ms(280); easing.type: Easing.OutQuint }
        SequentialAnimation {
            running: ventana.saliendo
            PauseAnimation { duration: 50 }
            NumberAnimation { target: capas; property: "opacity"; to: 0; duration: Movimiento.ms(280); easing.type: Easing.OutQuint }
        }
        Keys.onPressed: e => {
            const n = ventana.nivel;
            e.accepted = true;
            if (e.key === Qt.Key_Down) n?.mover(1);
            else if (e.key === Qt.Key_Up) n?.mover(-1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space || e.key === Qt.Key_Right) n?.pulsar(e.key === Qt.Key_Right);
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backspace) { if (ventana.pila.length > 1) ventana.volver(); }
            else if (e.key === Qt.Key_Escape) ventana.volver();
            else e.accepted = false;
        }

        Repeater {
            id: niveles
            model: ScriptModel { values: ventana.pila }
            Rectangle {
                id: nivel
                required property var modelData
                required property int index
                // De donde sale: el renglon del nivel anterior.
                readonly property var padre: index > 0 ? niveles.itemAt(index - 1) : null
                readonly property real pide: {
                    let m = 0;
                    for (let i = 0; i < filas.count; i++) m = Math.max(m, filas.itemAt(i)?.pide ?? 0);
                    return Math.min(360, m || 120);
                }
                readonly property real lleno: Math.min(columna.implicitHeight, ventana.height - ventana.arriba - 20) + 8
                property real ySale: 0
                Component.onCompleted: { if (padre) ySale = padre.y + padre.renglon(modelData) - 4; aparece.start(); }

                x: !padre ? Math.max(8, Math.min(ventana.width - 8 - width, ventana.ancla - width / 2))
                    : padre.x + padre.width + width + 8 <= ventana.width ? padre.x + padre.width : padre.x - width
                y: !padre ? ventana.arriba : Math.max(8, Math.min(ventana.height - lleno - 8, ySale))
                width: pide
                height: lleno
                Behavior on height { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
                opacity: 0
                NumberAnimation { id: aparece; target: nivel; property: "opacity"; to: 1; duration: Movimiento.ms(nivel.index > 0 ? 280 : 0); easing.type: Easing.OutQuint }
                radius: 5
                color: "#223034"
                Sombra { z: -1; anchors.fill: parent; radio: 5; difuso: 4; tono: Qt.rgba(0, 0, 0, 0.1) }

                QsMenuOpener { id: abridor; menu: nivel.modelData }
                // Si alguno se marca, todos dejan lugar para la marca.
                readonly property bool conMarca: abridor.children.values.some(e => e.buttonType !== QsMenuButtonType.None)

                function renglon(e) { for (let i = 0; i < filas.count; i++) if (filas.itemAt(i)?.modelData === e) return 4 + filas.itemAt(i).y - rec.valor; return 0; }
                property int marcada: -1
                function mover(d) {
                    const n = filas.count;
                    let i = marcada < 0 && d < 0 ? 0 : marcada;
                    for (let v = 0; v < n; v++) {
                        i = (i + d + n) % n;
                        if (filas.itemAt(i)?.sirve) { marcada = i; break; }
                    }
                    const f = filas.itemAt(marcada);
                    if (!f) return;
                    if (f.y < rec.meta) rec.meta = rec.sujetar(f.y);
                    else if (f.y + f.height > rec.meta + recorte.height) rec.meta = rec.sujetar(f.y + f.height - recorte.height);
                }
                function pulsar(soloEntrar) {
                    const f = filas.itemAt(marcada);
                    if (!f || (soloEntrar && !f.modelData.hasChildren)) return;
                    f.elegir();
                    if (f.modelData.hasChildren) Qt.callLater(() => ventana.nivel?.mover(1));
                }

                Recorrido { id: rec; maximo: Math.max(0, columna.implicitHeight + 8 - nivel.lleno) }
                // Un clic en la caja no cierra.
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: r => rec.rueda(r) }

                Item {
                    id: recorte
                    y: 4
                    width: parent.width
                    height: Math.max(0, parent.height - 8)
                    clip: true
                    Letra {
                        // Algunas apps tardan en mandar su menu.
                        visible: filas.count === 0
                        x: 10
                        y: 4
                        text: "Sin opciones"
                        osu: 17
                        peso: Font.Medium
                        opacity: 0.2
                    }
                    Column {
                        id: columna
                        y: -rec.valor
                        width: parent.width
                        Repeater {
                            id: filas
                            model: abridor.children
                            Rectangle {
                                id: fila
                                required property var modelData     // QsMenuEntry
                                required property int index
                                readonly property bool raya: modelData.isSeparator
                                readonly property bool sirve: !raya && modelData.enabled
                                readonly property bool elegible: modelData.buttonType !== QsMenuButtonType.None
                                readonly property bool puesta: elegible && modelData.checkState !== Qt.Unchecked
                                readonly property bool senalada: sirve && (index === nivel.marcada || ventana.pila[nivel.index + 1] === modelData)
                                readonly property real pide: raya ? 0 : texto.x + negritas.implicitWidth + 10 + (modelData.hasChildren ? 23 : 0)
                                function elegir() {
                                    if (!sirve || ventana.saliendo) return;
                                    if (modelData.hasChildren) ventana.abrir(nivel.index, modelData);
                                    else { Sonidos.toca("menu-open-select"); modelData.triggered(); ventana.cerrar(); }
                                }

                                width: columna.width
                                implicitHeight: raya ? 5 : 25
                                color: senalada ? "#172023" : "transparent"
                                onSenaladaChanged: if (senalada) Sonidos.pasar()

                                Rectangle {
                                    visible: fila.raya
                                    anchors.centerIn: parent
                                    width: parent.width * 0.9
                                    height: 1.2
                                    color: "#3d484b"
                                }
                                Item {
                                    visible: !fila.raya
                                    anchors.fill: parent
                                    opacity: fila.sirve ? 1 : 0.2
                                    Icono {
                                        visible: fila.elegible
                                        x: 15 - width / 2
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: fila.modelData.buttonType === QsMenuButtonType.RadioButton ? (fila.puesta ? "󰐾" : "󰄰") : fila.puesta ? "󰸞" : ""
                                        font.pixelSize: 14
                                    }
                                    IconImage {
                                        id: imagen
                                        visible: source != ""
                                        x: nivel.conMarca ? 30 : 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitSize: 15
                                        source: fila.modelData.icon
                                    }
                                    // Las dos letras ocupan lugar: el ancho no cambia al ponerse en negritas.
                                    Letra {
                                        id: texto
                                        x: (nivel.conMarca ? 30 : 10) + (imagen.visible ? 23 : 0)
                                        width: Math.min(implicitWidth, parent.width - x - 10)
                                        anchors.verticalCenter: parent.verticalCenter
                                        textFormat: Text.PlainText
                                        text: fila.modelData.text
                                        osu: 17
                                        peso: Font.Medium
                                        opacity: 1 - negritas.opacity
                                    }
                                    Letra {
                                        id: negritas
                                        x: texto.x
                                        width: Math.min(implicitWidth, parent.width - x - 10)
                                        anchors.verticalCenter: parent.verticalCenter
                                        textFormat: Text.PlainText
                                        text: fila.modelData.text
                                        osu: 17
                                        peso: Font.Black
                                        opacity: fila.senalada ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(80); easing.type: Easing.OutQuint } }
                                    }
                                    Icono {
                                        visible: fila.modelData.hasChildren
                                        x: parent.width - 14 - width / 2
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "󰅂"
                                        font.pixelSize: 18
                                    }
                                }
                                // Al quedarse en un renglon se abre su submenu, o se cierra el de otro.
                                Timer {
                                    running: toca.containsMouse && !ventana.saliendo
                                    interval: 100
                                    onTriggered: {
                                        if (fila.sirve && fila.modelData.hasChildren) ventana.abrir(nivel.index, fila.modelData);
                                        else if (ventana.pila.length > nivel.index + 1) ventana.pila = ventana.pila.slice(0, nivel.index + 1);
                                    }
                                }
                                MouseArea {
                                    id: toca
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: fila.sirve ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onEntered: nivel.marcada = fila.sirve ? fila.index : -1
                                    onExited: if (nivel.marcada === fila.index) nivel.marcada = -1
                                    onClicked: fila.elegir()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
