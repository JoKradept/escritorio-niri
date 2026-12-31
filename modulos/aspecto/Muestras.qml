import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de tonos para elegir de un clic.
RowLayout {
    id: muestras

    property string etiqueta: "Colores listos"
    property string palabras: "tono color muestra acento accent hue"
    property var tonos: []
    property real valor: 0
    signal elegido(int tono)

    Layout.fillWidth: true
    Layout.leftMargin: 6
    spacing: 8

    Repeater {
        model: muestras.tonos
        Item {
            id: muestra
            required property int modelData
            readonly property bool elegida: modelData === muestras.valor
            Layout.fillWidth: true
            implicitHeight: 34
            // El acento (#66ccff, tono 200) girado como lo haria Tema con ese tono.
            Forma {
                anchors.fill: parent
                radius: Tema.radioForma
                color: Qt.hsla((muestra.modelData % 360) / 360, 1, area.containsMouse ? 0.76 : 0.7, 1)
                border.width: muestra.elegida ? 3 : 0
                border.color: Tema.texto
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: muestras.elegido(muestra.modelData)
            }
            activeFocusOnTab: true
            Keys.onPressed: e => Tema.tecla(e, muestra, () => muestras.elegido(muestra.modelData))
            Enfoque {}
        }
    }
}
