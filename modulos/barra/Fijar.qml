import QtQuick
import qs.nucleo

// El alfiler chiquito en la esquina de lo que se queda a la vista aunque la barra este escondida. Se elige en Super+O.
Icono {
    property string clave: ""
    property var duena                      // la barra (no `barra`: `barra: barra` se leeria a si misma)

    visible: duena ? duena.fijos.includes(clave) : false
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.margins: -2
    z: 10
    text: "󰐃"
    tam: "chico"
    tono: Tema.amarillo
}
