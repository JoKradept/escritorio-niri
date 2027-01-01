import QtQuick
import Quickshell
import Quickshell.Wayland

// La ventanita de la barra (TableroCuerpo) en su propia ventana: niri la oculta de lo que se graba o comparte
// (namespace "-privado"). Las que no son privadas van en el lienzo (TableroHoja), que abre mas rapido.
PanelWindow {
    id: tablero

    property alias ancla: cuerpo.ancla
    property int arriba: 56
    property alias contenido: cuerpo.contenido
    property alias saliendo: cuerpo.saliendo
    property bool sinTeclado: false         // lo sigue usando el panel de abajo
    readonly property alias encima: cuerpo.encima
    signal cerrar

    anchors { top: true; left: true; right: true }
    margins.top: arriba
    implicitHeight: (screen?.height ?? 1080) - arriba
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Arriba del velo.
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-barra-panel-privado"
    // Toma el teclado mientras esta abierta: Tab recorre los controles, Esc la cierra.
    WlrLayershell.keyboardFocus: saliendo || sinTeclado ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: Region { item: tablero.saliendo ? null : cuerpo.marco }

    TableroCuerpo {
        id: cuerpo
        width: tablero.screen?.width ?? 1920
        height: tablero.implicitHeight
        onCerrar: tablero.cerrar()
    }
}
