import QtQuick
import qs.nucleo

// Boton de accion de una notificacion: barra inclinada plana, con una raya de color a la izquierda.
Item {
    id: accion
    property string texto: ""
    property string icono: ""
    property color tono: Tema.azul
    signal pulsado
    implicitWidth: fila.implicitWidth + 26
    implicitHeight: 28
    Forma {
        anchors.fill: parent
        color: Tema.alfa(accion.tono, toque.pressed ? 0.34 : toque.containsMouse ? 0.24 : 0.14)
        Behavior on color { Tinte {} }
    }
    Forma {
        x: 4; width: 3; y: 5; height: parent.height - 10
        radius: 1
        color: accion.tono
    }
    Row {
        id: fila
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: 2
        spacing: 6
        Icono { visible: accion.icono !== ""; text: accion.icono; tam: "chico"; tono: accion.tono; anchors.verticalCenter: parent.verticalCenter }
        Texto { visible: accion.texto !== ""; text: accion.texto; tipo: "control"; tono: Tema.texto; anchors.verticalCenter: parent.verticalCenter }
    }
    Suena { target: toque; tipo: "button" }
    MouseArea {
        id: toque
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: accion.pulsado()
    }
}
