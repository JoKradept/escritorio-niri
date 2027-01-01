import QtQuick
import qs.nucleo

// Renglon de la ventanita de Opciones. Con `lapiz`, a la derecha lleva el boton que edita.
Item {
    id: fila
    property string icono
    property string texto
    property color tono: Tema.texto
    property bool lapiz: false
    signal pulsada
    signal editada
    width: parent.width
    height: 32
    Rectangle { anchors.fill: parent; radius: 6; color: zona.containsMouse ? Tema.superficie2 : Tema.superficie; Behavior on color { Tinte {} } }
    Icono { id: dibujo; x: 10; anchors.verticalCenter: parent.verticalCenter; text: fila.icono; tono: fila.tono }
    Letra {
        anchors.left: dibujo.right
        anchors.leftMargin: 9
        anchors.right: parent.right
        anchors.rightMargin: fila.lapiz ? 34 : 8
        anchors.verticalCenter: parent.verticalCenter
        text: fila.texto
        textFormat: Text.PlainText
        osu: 16
        peso: Font.DemiBold
        tono: fila.tono
        elide: Text.ElideRight
    }
    Suena { target: zona }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fila.pulsada() }
    BotonChico { visible: fila.lapiz; anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter; icono: "󰏫"; ayuda: "Editar"; activeFocusOnTab: false; onPulsado: fila.editada() }
}
