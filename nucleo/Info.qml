import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Dato informativo como en los detalles de un mapa en osu!: etiqueta en negrita y el valor
// debajo en un tono claro ("Creador / conesaliiid"). Para cuadriculas (GridLayout).
ColumnLayout {
    id: info

    property string etiqueta: ""
    property string valor: ""
    property color tono: Qt.lighter(Tema.azul, 1.15)
    property bool envolver: false       // valor en varias lineas (p. ej. etiquetas)

    spacing: 1

    Texto {
        Layout.fillWidth: true
        text: info.etiqueta
        tipo: "control"
        font.weight: Font.Bold
        tono: Tema.texto
    }
    Texto {
        Layout.fillWidth: true
        text: info.valor === "" ? "-" : info.valor
        tipo: "control"
        tono: info.tono
        wrapMode: info.envolver ? Text.Wrap : Text.NoWrap
        elide: info.envolver ? Text.ElideNone : Text.ElideRight
    }
}
