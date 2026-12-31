import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste que solo informa:  AjusteDato { etiqueta: "Kernel"; valor: "7.3.11" }
Item {
    id: fila
    property string etiqueta: ""
    property string valor: ""
    property string palabras: ""            // otras palabras con las que la encuentra el buscador

    Layout.fillWidth: true
    implicitWidth: 420
    implicitHeight: Math.max(40, letra.implicitHeight + 16)

    Forma { anchors.fill: parent; radius: Tema.radioForma + 4; color: Tema.fondoMedio }
    Texto { id: nombre; x: 16; width: Math.min(implicitWidth, parent.width * 0.5); anchors.verticalCenter: parent.verticalCenter; text: fila.etiqueta; tipo: "control"; tono: Tema.textoSuave }
    Texto {
        id: letra
        anchors.right: parent.right
        anchors.rightMargin: 16
        width: parent.width - nombre.width - 48
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.Wrap
        text: fila.valor
        tipo: "control"
        font.weight: Font.Medium
    }
}
