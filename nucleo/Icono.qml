import QtQuick
import qs.nucleo

// Icono de Nerd Font (variante Mono). Es una caja cuadrada fija del tamano del dibujo con
// el caracter centrado: asi no empuja ni se encima con lo que tiene al lado (el caracter
// escalado de la variante Mono es mas grande que su celda de texto).
// tam: chico (14), normal (16), grande (20), titulo (24), enorme (32), gigante (44).
Item {
    id: icono

    property alias text: caracter.text
    property alias font: caracter.font
    property string tam: "normal"
    property color tono: Tema.textoSuave

    readonly property real lado: Math.round(Tema.iconos[tam] * 1.15)
    implicitWidth: lado
    implicitHeight: lado

    Text {
        id: caracter
        anchors.centerIn: parent
        color: icono.tono
        font.family: Tema.fuenteIconos
        font.pixelSize: Math.round(Tema.iconos[icono.tam] * Tema.escalaIconos)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
