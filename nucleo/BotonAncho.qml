import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Boton a todo lo ancho con triangulos, como "Restablecer a area completa" en osu!.
Item {
    id: boton

    property string texto: ""
    property color tono: Tema.morado
    property bool habilitado: true
    property string sonido: "button"        // ver Suena
    signal pulsado

    Layout.fillWidth: true
    implicitWidth: Math.max(160, letrero.implicitWidth + 48)
    implicitHeight: 40
    opacity: habilitado ? 1 : 0.4
    Behavior on opacity { Fundido {} }

    Apriete { baja: 4000; objetivo: boton; presionado: area.pressed }
    Lamina {
        anchors.fill: parent
        semilla: boton.texto
        tono: boton.tono
        color: area.containsMouse ? Qt.lighter(boton.tono, 1.15) : boton.tono
        Behavior on color { Tinte {} }
    }
    Texto {
        id: letrero
        anchors.centerIn: parent
        text: boton.texto
        tipo: "control"
        font.weight: Font.Bold
        tono: "#ffffff"
    }
    Suena { target: area; tipo: boton.sonido }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: boton.habilitado
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: boton.pulsado()
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { if (boton.habilitado) boton.pulsado(); })
    Enfoque {}
}
