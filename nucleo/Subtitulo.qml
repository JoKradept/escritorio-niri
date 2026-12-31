import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Subtitulo de un grupo de controles dentro de un Apartado ("General", "Sonido", "Fondo" en osu!).
Texto {
    readonly property string etiqueta: text     // al buscar se esconde si no coincide

    // A lo ancho y bajando de renglon: un texto largo no ensancha el Apartado (se salian los controles).
    Layout.fillWidth: true
    wrapMode: Text.Wrap
    Layout.leftMargin: 6
    Layout.topMargin: 8
    Layout.bottomMargin: 4
    tipo: "titulo"
    font.pixelSize: 19
    font.weight: Font.Medium
}
