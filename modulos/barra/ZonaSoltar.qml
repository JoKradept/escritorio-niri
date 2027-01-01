import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Recuadro donde se suelta algo arrastrado; `encima`: lo que va a pasar si se suelta ahora.
Rectangle {
    id: zona
    property string icono: ""
    property string texto: ""
    property bool encima: false
    Layout.fillWidth: true
    implicitHeight: 96
    radius: 5
    color: Tema.barra.fondo
    border.width: 2
    border.color: encima ? Tema.barra.acento : Tema.barra.orilla
    Behavior on border.color { Tinte {} }
    Column {
        anchors.centerIn: parent
        width: parent.width - 32
        spacing: 6
        Icono { anchors.horizontalCenter: parent.horizontalCenter; text: zona.icono; tam: "grande"; tono: zona.encima ? Tema.barra.acento : Tema.barra.textoSuave }
        Letra { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; osu: 14; tono: Tema.barra.contenido; text: zona.texto }
    }
}
