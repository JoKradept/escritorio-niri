import QtQuick

// Fondo de la barra de arriba de osu!: gris parejo y una sombra que cae hacia abajo.
Rectangle {
    property bool conSombra: true
    color: "#191919"
    Rectangle {
        visible: parent.conSombra
        anchors.top: parent.bottom
        width: parent.width
        height: 24
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.35) }
            GradientStop { position: 1; color: "transparent" }
        }
    }
}
