import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Un atajo, solo para verlo:  Abrir la vista general ............ [Super] [I]
Item {
    id: fila
    property string etiqueta: ""
    property string palabras: ""
    property var combos: []

    Layout.fillWidth: true
    implicitWidth: 420
    implicitHeight: Math.max(40, letra.implicitHeight + 16, teclas.implicitHeight + 14)

    Forma { anchors.fill: parent; radius: Tema.radioForma + 4; color: Tema.fondoMedio }
    Texto {
        id: letra
        x: 16
        width: teclas.x - 24
        anchors.verticalCenter: parent.verticalCenter
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        text: fila.etiqueta
        tipo: "control"
    }
    Column {
        id: teclas
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Repeater {
            model: fila.combos
            Row {
                required property var modelData
                anchors.right: parent.right
                spacing: 3
                Repeater {
                    model: parent.modelData
                    Rectangle {
                        required property string modelData
                        width: Math.max(22, nombre.implicitWidth + 12)
                        height: 22
                        radius: 5
                        color: Tema.superficie2
                        Texto { id: nombre; anchors.centerIn: parent; textFormat: Text.PlainText; text: parent.modelData; tipo: "detalle" }
                    }
                }
            }
        }
    }
}
