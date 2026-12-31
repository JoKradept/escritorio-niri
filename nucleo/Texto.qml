import QtQuick
import qs.nucleo

// Texto con los tipos del tema: titulo, subtitulo, cuerpo, etiqueta, detalle, mini.
Text {
    property string tipo: "cuerpo"
    property color tono: Tema.tipos[tipo].tono

    color: tono
    font.family: Tema.fuente
    font.pixelSize: Tema.tipos[tipo].tam
    font.weight: Tema.tipos[tipo].peso
    elide: Text.ElideRight
}
