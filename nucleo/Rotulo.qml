import QtQuick
import qs.nucleo

// Nombre de un ajuste (FormFieldCaption de osu!): con `ayuda`, un signo de pregunta que la dice al pasar el raton.
Item {
    id: rotulo
    property string texto: ""
    property string ayuda: ""
    property real osu: 14
    property color tono: Tema.panel.contenido
    implicitHeight: letra.implicitHeight

    Letra {
        id: letra
        width: parent.width - (rotulo.ayuda !== "" ? 15 : 0)
        text: rotulo.texto
        osu: rotulo.osu
        peso: Font.Medium
        tono: rotulo.tono
        wrapMode: Text.Wrap
        elide: Text.ElideNone
    }
    Icono {
        visible: rotulo.ayuda !== ""
        x: letra.contentWidth + 2
        y: letra.height - height
        height: 14
        text: "󰋗"
        font.pixelSize: 19
        tono: rotulo.tono
    }
    HoverHandler { id: sobre; enabled: rotulo.ayuda !== "" }
    Globo { visible: sobre.hovered; texto: rotulo.ayuda }
}
