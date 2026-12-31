import QtQuick
import qs.nucleo

// Boton de las barras de la captura: icono, y letras si caben. `marcado`: la herramienta en uso.
Item {
    id: boton
    property string icono: ""
    property string texto: ""
    property string ayuda: ""
    property bool conTexto: false
    property bool conFlecha: false          // abre un menu
    property bool marcado: false
    property bool principal: false
    property color tono: Tema.acento
    signal pulsado
    readonly property real inclinacion: 0
    readonly property real radio: 6
    implicitWidth: conTexto || conFlecha ? fila.implicitWidth + 18 : 34
    implicitHeight: 34
    opacity: enabled ? 1 : 0.35

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: boton.principal ? (toca.containsMouse ? Qt.lighter(boton.tono, 1.12) : boton.tono)
             : boton.marcado ? Tema.alfa(boton.tono, toca.containsMouse ? 0.42 : 0.3) : Tema.alfa("#ffffff", toca.containsMouse ? 0.1 : 0)
        border.width: boton.marcado ? 1 : 0
        border.color: boton.tono
        Behavior on color { Tinte {} }
    }
    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 6
        readonly property color letra: boton.principal ? Tema.textoSobreColor : boton.marcado ? "#ffffff" : Tema.contenido
        Icono { id: ic; anchors.verticalCenter: parent.verticalCenter; text: boton.icono; tono: fila.letra; Apriete { objetivo: ic; presionado: toca.pressed; minimo: 0.8 } }
        Letra { visible: boton.conTexto; anchors.verticalCenter: parent.verticalCenter; text: boton.texto; osu: 16; peso: Font.Bold; tono: fila.letra }
        Icono { visible: boton.conFlecha; anchors.verticalCenter: parent.verticalCenter; text: "󰅀"; tam: "chico"; tono: Tema.textoTenue }
    }
    Suena { target: toca; tipo: "button" }
    MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: boton.pulsado() }
    Globo { visible: toca.containsMouse && !boton.principal && !boton.marcado && texto !== ""; texto: boton.conTexto && boton.ayuda === "" ? "" : boton.texto + (boton.ayuda !== "" ? "  ·  " + boton.ayuda : "") }
}
