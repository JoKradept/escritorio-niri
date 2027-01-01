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
    implicitWidth: 360
    implicitHeight: Math.max(nombre.implicitHeight, letra.implicitHeight) + 20

    FondoRenglon { anchors.fill: parent; apagado: true; color: Tema.panel.renglon }
    Rotulo { id: nombre; x: 9; width: parent.width * 0.4 - 9; anchors.verticalCenter: parent.verticalCenter; texto: fila.etiqueta }
    Letra {
        id: letra
        anchors.right: parent.right
        anchors.rightMargin: 9
        width: parent.width * 0.6 - 18
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.Wrap
        elide: Text.ElideNone
        text: fila.valor
        osu: 14
        peso: Font.Medium
    }
}
