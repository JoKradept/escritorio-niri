import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// La ventanita que sale de un boton de la barra (internet, bluetooth, audio, musica, USB, avisos), como
// los paneles que abre la barra de osu!. Que forma toma lo dice su contenido (ver Cajon):
//   "panel": cuelga de la barra bajo su boton y se despliega hacia abajo; al irse se pliega hacia arriba.
//   "lateral": entra desde la orilla derecha.    "suelta": crece con un rebotito.
// Con `saliendo` se va (quien la muestra la deja viva ese instante). Solo lo que se ve recibe el raton.
// A tamano 1, sin agrandar como la barra: escalado, lo recortado se ve borroso (lo pidio jk).
// `privada` se fija al crearse: niri la oculta de lo que se graba o comparte (namespace "-privado").
PanelWindow {
    id: tablero

    property real ancla: 0                  // x del centro del boton
    property int arriba: 56
    property bool privada: false
    property Component contenido: null
    property bool saliendo: false
    property bool sinTeclado: false         // lo sigue usando el panel de abajo
    readonly property bool encima: (zona.hovered || (item?.recibe ?? false)) && !saliendo      // `recibe`: le arrastran algo encima
    signal cerrar

    readonly property var item: carga.item
    readonly property string forma: item?.forma ?? "panel"
    readonly property real anchoPantalla: screen?.width ?? 1920
    readonly property real altoLibre: (screen?.height ?? 1080) - arriba
    readonly property real margen: forma === "suelta" ? 10 : 0

    anchors { top: true; left: true; right: true }
    margins.top: arriba
    implicitHeight: altoLibre
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Arriba del velo (que va en Top): en la misma capa, niri a veces dejaba el velo encima.
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-barra-panel" + (privada ? "-privado" : "")
    // Toma el teclado mientras esta abierta: Tab recorre los controles, Esc la cierra.
    WlrLayershell.keyboardFocus: saliendo || sinTeclado ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: Region { item: tablero.saliendo ? null : marco }

    // Entrar y salir como los de osu! (PopIn y PopOut de NotificationOverlay, LoginOverlay y NowPlayingOverlay).
    property real abre: 0
    property real vista: 0
    readonly property int dura: Movimiento.ms(forma === "lateral" ? 600 : forma === "suelta" ? 500 : 400)
    ParallelAnimation {
        id: entra
        NumberAnimation {
            target: tablero; property: "abre"
            to: tablero.saliendo ? 0 : 1
            duration: tablero.dura
            easing.type: tablero.forma === "suelta" && !tablero.saliendo ? Easing.OutElastic : Easing.OutQuint
            easing.period: 0.6          // OutElasticHalf
        }
        NumberAnimation { target: tablero; property: "vista"; to: tablero.saliendo ? 0 : 1; duration: tablero.dura; easing.type: Easing.OutQuint }
    }
    onSaliendoChanged: entra.restart()
    Component.onCompleted: entra.restart()
    // Pasar de una ventanita a otra sin cerrar: la nueva entra desde el principio.
    onContenidoChanged: if (!saliendo) { entra.stop(); abre = 0; vista = 0; entra.start(); }

    // Lo que ocupa (con el hueco hasta la barra: cruzarlo no la cierra).
    Item {
        id: marco
        readonly property real ancho: tablero.item?.implicitWidth ?? 360
        readonly property real alto: tablero.item?.implicitHeight ?? 0
        width: ancho
        height: Math.max(1, alto + tablero.margen)
        x: tablero.forma === "lateral" ? tablero.anchoPantalla - ancho
         : Math.max(tablero.margen, Math.min(tablero.anchoPantalla - ancho - tablero.margen, Math.round(tablero.ancla - ancho / 2)))
        focus: true
        Keys.onEscapePressed: tablero.cerrar()
        Keys.onPressed: e => { if (e.matches(StandardKey.Paste) && tablero.item?.pegar) { tablero.item.pegar(); e.accepted = true; } }
        HoverHandler { id: zona }

        Item {
            id: caja
            y: tablero.margen
            x: tablero.forma === "lateral" ? marco.ancho * (1 - tablero.abre) : 0
            width: parent.width
            height: marco.alto * (tablero.forma === "panel" ? tablero.abre : 1)
            scale: tablero.forma === "suelta" ? 0.9 + 0.1 * tablero.abre : 1
            opacity: tablero.forma === "lateral" ? 1 : tablero.vista
            clip: tablero.forma === "panel" && tablero.abre < 0.999

            Forma {
                visible: tablero.forma !== "suelta"
                anchors.fill: parent
                inclinacion: 0
                radius: 0
                sombra: true
                color: Tema.barra.fondoMedio
            }
            // Lo que no es un control no deja pasar el clic a lo de abajo.
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            Loader {
                id: carga
                sourceComponent: tablero.contenido
            }
            Binding { target: carga.item; property: "altoMaximo"; value: tablero.forma === "lateral" ? tablero.altoLibre : tablero.altoLibre - 24 }
        }
    }
}
