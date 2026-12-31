import QtQuick
import qs.nucleo

// Boton redondo con anillo, como el de silenciar en el volumen de osu!.
Item {
    id: boton

    property string icono: ""
    property real tamano: 32
    property color tono: "#ffffff"
    property color fondo: "transparent"     // si flota sobre la pantalla, un fondo oscuro
    readonly property bool encima: area.containsMouse
    signal pulsado

    implicitWidth: tamano
    implicitHeight: tamano

    // Al cambiar el dibujo (sonido / silencio) da un brinquito.
    onIconoChanged: efecto.brincar()
    Apriete { id: efecto; objetivo: boton; presionado: area.pressed; minimo: 0.82 }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: boton.fondo
    }
    // Medido en osu!: anillo de 8 % del boton, el doble de claro que el centro.
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Tema.alfa(boton.tono, area.containsMouse ? 0.16 : 0.08)
        border.width: Math.max(2, boton.tamano * 0.085)
        border.color: Tema.alfa(boton.tono, area.containsMouse ? 0.32 : 0.18)
        Behavior on color { Tinte {} }
        Behavior on border.color { Tinte {} }
    }
    Icono {
        anchors.centerIn: parent
        text: boton.icono
        font.pixelSize: Math.round(boton.tamano * 0.84)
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
