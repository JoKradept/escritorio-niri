import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo

// Menu de apagar, como el menu principal de osu!: la galleta y la banda con un bloque por accion.
// La galleta sale de la esquina, donde esta la del menu de aplicaciones, llega al centro, se hace a un
// lado y de ella salen los bloques. Detras se ve el escritorio: es lo que lo distingue del bloqueo.
// Flechas y Enter, o el raton. Esc, la galleta o un clic fuera de la banda lo cierran.
Lanzador {
    id: lanzador
    nombre: "apagar"
    tarda: Movimiento.ms(500)

    // Todo lo que puede salir. `defecto: false`: no sale hasta que se elige. Apagar siempre queda: el menu nunca esta vacio.
    readonly property var todas: [
        { clave: "salir", texto: "Cerrar sesión", icono: "󰍃", tono: "#555555", cuidado: true, hacer: () => Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]) },
        { clave: "bloquear", texto: "Bloquear", icono: "󰌾", tono: "#2f7fa8", hacer: () => Paneles.llamar("bloqueo", "bloquear") },
        { clave: "suspender", texto: "Suspender", icono: "󰒲", tono: "#6644cc", hacer: () => Paneles.llamar("bloqueo", "suspender") },
        { clave: "hibernar", defecto: false, texto: "Hibernar", icono: "󰤁", tono: "#3d5ab8", hacer: () => Paneles.llamar("bloqueo", "hibernar") },
        { clave: "reiniciar", texto: "Reiniciar", icono: "󰜉", tono: "#eeaa00", cuidado: true, hacer: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { clave: "apagar", texto: "Apagar", icono: "󰐥", tono: "#ed3399", cuidado: true, hacer: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    ]
    function sale(a) { return a.clave === "apagar" || Preferencias.leer("apagar." + a.clave, a.defecto ?? true) === true; }
    readonly property var acciones: todas.filter(a => sale(a) && (a.clave !== "hibernar" || hiberna))
    readonly property bool conSalir: acciones[0].clave === "salir"      // va sola, a la izquierda de la galleta
    readonly property bool confirma: Preferencias.leer("apagar.confirmar", true) !== false

    // Hibernar pide swap y arranque preparado: lo sabe logind. Solo se pregunta si se eligio.
    property bool hiberna: false
    Process {
        running: Preferencias.leer("apagar.hibernar", false) === true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]
        stdout: StdioCollector { onStreamFinished: lanzador.hiberna = /yes|challenge/.test(text) }
    }
    AjustesApagar { menu: lanzador }

    panel: Component {
        PanelWindow {
            id: ventana
            screen: lanzador.pantalla
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-apagar"
            WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            property bool saliendo: false       // lo pone Lanzador al cerrar
            mask: saliendo ? sinRaton : null
            Region { id: sinRaton }
            property int elegida: lanzador.conSalir ? 1 : 0

            property bool llego: false
            Timer { interval: Movimiento.ms(200); running: true; onTriggered: ventana.llego = true }
            Resorte { id: velo; inicio: 0; meta: ventana.saliendo ? 0 : 1; dura: 500; completo: true }
            QtObject {
                id: viaje
                property real valor: 0
                onValorChanged: if (valor > 0) Paneles.galletaFuera = true
                readonly property NumberAnimation va: NumberAnimation { target: viaje; property: "valor"; to: 1; duration: Movimiento.ms(200); easing.type: Easing.InQuad; running: true }
            }
            Component.onDestruction: Paneles.galletaFuera = false
            QtObject {
                id: abre
                property real valor: ventana.llego && !ventana.saliendo ? 1 : 0
                Behavior on valor { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutExpo } }
            }

            Item {
                anchors.fill: parent
                focus: true
                opacity: ventana.saliendo ? 1 - velo.avance : 1
                Keys.onPressed: e => {
                    e.accepted = true;
                    const n = lanzador.acciones.length;
                    if (e.key === Qt.Key_Escape) lanzador.cerrar();
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) ventana.elegida = (ventana.elegida + 1) % n;
                    else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) ventana.elegida = (ventana.elegida + n - 1) % n;
                    else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) && !e.isAutoRepeat)
                        (!lanzador.conSalir ? bloques.itemAt(ventana.elegida) : ventana.elegida === 0 ? izquierda : bloques.itemAt(ventana.elegida - 1)).pulsar();
                    else e.accepted = false;
                }
                Rectangle { anchors.fill: parent; color: "#120d10"; opacity: Math.min(1, 0.72 * Tema.sombra("apagar.sombra")) * Math.max(0, velo.valor) }
                MouseArea { anchors.fill: parent; onClicked: lanzador.cerrar() }

                Rectangle {
                    width: parent.width
                    height: 134 * lienzo.scale * Math.max(0, abre.valor)
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#2e2e2e"
                    MouseArea { anchors.fill: parent }
                }
                // Todo en las medidas del juego (1920 x 1080), agrandado junto.
                Item {
                    id: lienzo
                    anchors.centerIn: parent
                    width: 1920
                    height: 1080
                    scale: Math.min(parent.width / 1920, parent.height / 1080)
                    // De la esquina (medidas de Pie.qml: 810 de alto) al centro, y de ahi a un lado.
                    readonly property real esquina: parent.height / 810 / scale
                    readonly property real centro: 960 - 307 * abre.valor + (parent.width / 2 / scale - 76.5 * esquina) * (1 - viaje.valor)
                    component Bloque: BotonMenu {
                        apertura: abre.valor
                        property int lugar
                        readonly property var cual: lanzador.acciones[lugar]
                        texto: cual.texto
                        icono: cual.icono
                        tono: cual.tono
                        cuidado: lanzador.confirma && (cual.cuidado ?? false)
                        elegido: ventana.elegida === lugar
                        onEncimaChanged: if (encima) ventana.elegida = lugar
                        onPulsado: { lanzador.cerrar(); cual.hacer(); }
                    }
                    Bloque { id: izquierda; visible: lanzador.conSalir; lugar: 0; y: 473; x: lienzo.centro - 133 * abre.valor - width }
                    Row {
                        y: 473
                        x: lienzo.centro + 127 * abre.valor
                        spacing: -1
                        Repeater { id: bloques; model: lanzador.acciones.length - (lanzador.conSalir ? 1 : 0); Bloque { required property int index; lugar: index + (lanzador.conSalir ? 1 : 0) } }
                    }
                    Logo {
                        lado: 187 * lienzo.esquina + (420 - 187 * lienzo.esquina) * viaje.valor - 100 * abre.valor
                        x: lienzo.centro - lado / 2
                        y: 540 + 369 * lienzo.esquina * (1 - viaje.valor) - lado / 2
                        onPulsado: lanzador.cerrar()
                    }
                }
            }
        }
    }
}
