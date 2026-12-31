import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// La ventanita que sale de un boton de la barra (internet, bluetooth, audio, musica, USB, avisos), como
// los paneles que abre la barra de osu!. Que forma toma lo dice su contenido (ver Cajon):
//   "panel": cuelga de la barra bajo su boton y se despliega hacia abajo; al irse se mete hacia arriba.
//   "lateral": entra desde la orilla derecha.    "suelta": brota con un rebotito.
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
    readonly property bool encima: zona.hovered && !saliendo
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
    WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: Region { item: tablero.saliendo ? null : marco }

    Resorte {
        id: entra
        inicio: 0
        meta: tablero.saliendo ? 0 : 1
        respuesta: tablero.saliendo ? 0.22 : tablero.forma === "suelta" ? 0.32 : 0.3
        freno: tablero.saliendo || tablero.forma !== "suelta" ? 1 : 0.55
    }
    // Pasar de una ventanita a otra sin cerrar: la nueva entra desde el principio.
    onContenidoChanged: if (!saliendo && entra.lista) { entra.saltar(0); entra.arrancar(); }

    // Lo que ocupa (con el hueco hasta la barra: cruzarlo no la cierra).
    Item {
        id: marco
        readonly property real ancho: tablero.item?.implicitWidth ?? 360
        readonly property real alto: tablero.item?.implicitHeight ?? 0
        readonly property real e: Math.max(0, Math.min(1, entra.valor))
        width: ancho
        height: Math.max(1, alto + tablero.margen)
        x: tablero.forma === "lateral" ? tablero.anchoPantalla - ancho
         : Math.max(tablero.margen, Math.min(tablero.anchoPantalla - ancho - tablero.margen, Math.round(tablero.ancla - ancho / 2)))
        focus: true
        Keys.onEscapePressed: tablero.cerrar()
        HoverHandler { id: zona }

        Item {
            id: caja
            y: tablero.margen + (tablero.saliendo && tablero.forma !== "lateral" ? -60 * (1 - marco.e) : 0)
            x: tablero.forma === "lateral" ? marco.ancho * (1 - marco.e) : 0
            width: parent.width
            // El panel se despliega; al irse sube entero.
            height: marco.alto * (tablero.forma === "panel" && !tablero.saliendo ? marco.e : 1)
            scale: tablero.forma === "suelta" ? 0.9 + 0.1 * entra.valor : 1
            opacity: tablero.forma === "lateral" ? 1 : Math.min(1, marco.e * 1.8)
            clip: tablero.forma === "panel" && !tablero.saliendo && marco.e < 0.999

            Forma {
                visible: tablero.forma !== "suelta"
                anchors.fill: parent
                inclinacion: 0
                radius: 0
                sombra: true
                color: Tema.fondoMedio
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
