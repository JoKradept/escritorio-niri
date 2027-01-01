import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Subtitulo de un grupo de controles dentro de un Apartado (SettingsSubsection de osu!).
Letra {
    readonly property string etiqueta: text     // al buscar se esconde si no coincide

    // A lo ancho y bajando de renglon: un texto largo no ensancha el Apartado (se salian los controles).
    Layout.fillWidth: true
    wrapMode: Text.Wrap
    elide: Text.ElideNone
    Layout.leftMargin: 5
    Layout.topMargin: 10
    Layout.bottomMargin: 10
    osu: 20
    peso: Font.Medium
}
