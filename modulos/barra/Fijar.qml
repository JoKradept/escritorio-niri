import QtQuick
import qs.nucleo

// Clic derecho sobre la hora: fijarla (o soltarla) para verla siempre, aunque la barra este escondida. En los
// botones el clic derecho es de Acciones: ahi solo pone el alfiler y se fijan en Super+O. Se pone dentro de lo que se fija; el clic izquierdo pasa de largo.
// Fijado lleva un alfiler chiquito en la esquina.
MouseArea {
    id: fijar

    property string clave: ""
    property var duena                      // la barra (no `barra`: `barra: barra` se leeria a si misma)
    readonly property bool fijo: duena ? duena.fijos.includes(clave) : false

    anchors.fill: parent
    acceptedButtons: Qt.RightButton
    onClicked: duena.alternarFijo(clave)
    z: 10

    Icono {
        visible: fijar.fijo
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: -2
        text: "󰐃"
        tam: "chico"
        tono: Tema.amarillo
    }
}
