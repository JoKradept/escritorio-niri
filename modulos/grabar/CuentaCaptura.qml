import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Segundos que faltan para congelar la pantalla. Un clic la cancela.
PanelWindow {
    id: cuenta
    property int segundos: 0
    signal cancelada
    anchors.bottom: true
    margins.bottom: 40
    implicitWidth: 180
    implicitHeight: 60
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-captura-privado"
    Rectangle {
        anchors.centerIn: parent
        width: 160; height: 44; radius: 22
        color: Tema.alfa(Tema.fondo, 0.95)
        border.width: 1
        border.color: Tema.superficie
        Letra { anchors.centerIn: parent; text: toca.containsMouse ? "Cancelar" : "Captura en " + cuenta.segundos; osu: 18; peso: Font.Bold }
        MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cuenta.cancelada() }
    }
}
