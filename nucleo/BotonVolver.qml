import QtQuick
import qs.nucleo

// Boton "Atras" de osu! (ScreenBackButton): ancho, rosa, con la orilla clara abajo.
Item {
    id: boton

    property string texto: "Atrás"
    property string icono: "󰅁"
    property color tono: "#de31ae"
    property color orilla: "#ff86dd"
    signal pulsado

    implicitWidth: 240
    implicitHeight: 50

    Apriete { objetivo: boton; presionado: area.pressed }

    property color cuerpo: area.containsMouse ? Tema.claro(tono, 0.2) : tono
    property color claro: area.containsMouse ? Tema.claro(orilla, 0.2) : orilla
    Behavior on cuerpo { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }
    Behavior on claro { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }
    Relieve { anchors.fill: parent; radius: 7; arriba: boton.cuerpo; abajo: boton.claro }
    Forma { anchors.fill: parent; anchors.margins: Tema.huecoRelieve; radius: 5.5; color: boton.cuerpo }
    Icono {
        x: boton.width / 2 - 36 - width / 2
        anchors.verticalCenter: parent.verticalCenter
        text: boton.icono
        tam: "titulo"
        tono: "#ffffff"
    }
    LetraSombra {
        x: boton.width / 2 + 8.5 - width / 2
        anchors.verticalCenter: parent.verticalCenter
        text: boton.texto
        osu: 17
        peso: Font.Medium
        tono: "#ffffff"
    }
    Destello { id: destello; radius: 7 }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { destello.dar(); boton.pulsado(); }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { boton.pulsado(); })
    Enfoque {}
}
