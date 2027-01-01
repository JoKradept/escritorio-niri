import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Boton ancho de una ventanita: el icono arriba y su nombre abajo. Van varios en una fila.
Item {
    id: boton

    property string icono: ""
    property string texto: ""
    property color tono: Tema.texto
    signal pulsado
    readonly property real inclinacion: 0
    readonly property real radio: 5

    Layout.fillWidth: true
    Layout.preferredWidth: 1                // todos iguales
    implicitHeight: 62
    FondoRenglon { anchors.fill: parent; encima: area.containsMouse }
    Column {
        anchors.centerIn: parent
        spacing: 5
        Icono { anchors.horizontalCenter: parent.horizontalCenter; text: boton.icono; tam: "grande"; tono: boton.tono }
        Letra { anchors.horizontalCenter: parent.horizontalCenter; text: boton.texto; osu: 14; peso: Font.DemiBold }
    }
    Suena { target: area }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: boton.pulsado() }
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => boton.pulsado())
    Enfoque {}
}
