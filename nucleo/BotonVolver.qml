import QtQuick
import qs.nucleo

// Boton "Atras" de osu!: ancho, rosa, con la orilla clara abajo (relieve). Con el raton
// encima la flecha se corre hacia la izquierda.
Item {
    id: boton

    property string texto: "Atrás"
    property string icono: "󰅁"
    property color tono: "#de31ae"
    property color orilla: "#ff86dd"
    signal pulsado

    implicitWidth: 240
    implicitHeight: 49

    Apriete { objetivo: boton; presionado: area.pressed }

    property color fondo: area.containsMouse ? Qt.lighter(tono, 1.1) : tono
    Behavior on fondo { Tinte {} }
    Relieve {
        anchors.fill: parent
        arriba: boton.fondo
        abajo: boton.orilla
    }
    Forma {
        anchors.fill: parent
        anchors.margins: Tema.huecoRelieve
        radius: Tema.radioDentro(Tema.radioForma, Tema.huecoRelieve)
        color: boton.fondo
    }
    Icono {
        x: boton.width * 0.37 - width / 2 - jala.valor
        Resorte { id: jala; meta: area.pressed ? 18 : area.containsMouse ? 12 : 0; tipo: "vivo" }
        anchors.verticalCenter: parent.verticalCenter
        text: boton.icono
        tam: "enorme"
        tono: "#ffffff"
    }
    Texto {
        x: boton.width * 0.54 - width / 2
        anchors.verticalCenter: parent.verticalCenter
        text: boton.texto
        tipo: "opcion"
        font.weight: Font.Medium
        tono: "#ffffff"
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
