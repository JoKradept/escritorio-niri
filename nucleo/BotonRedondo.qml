import QtQuick
import qs.nucleo

// Boton redondo con orilla (MuteButton de osu!).
Item {
    id: boton

    property string icono: ""
    property real tamano: 32
    property color tono: "#ffffff"
    readonly property bool encima: area.containsMouse
    signal pulsado

    implicitWidth: tamano
    implicitHeight: tamano

    // Al cambiar el dibujo (sonido / silencio) da un brinquito.
    onIconoChanged: efecto.brincar()
    Apriete { id: efecto; objetivo: boton; presionado: area.pressed; minimo: 0.82 }

    // El boton va sumado al circulo (#111) de la perilla: por eso se ve #222 y su orilla #333.
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "#222222"
        border.width: boton.tamano * 0.1
        border.color: area.containsMouse ? "#ff99cc" : "#333333"
        Behavior on border.color { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
    }
    Icono {
        anchors.centerIn: parent
        text: boton.icono
        font.pixelSize: Math.round(boton.tamano * 0.72)
        tono: boton.tono
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: boton.pulsado()
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { boton.pulsado(); })
    Enfoque {}
}
