import QtQuick
import qs.nucleo

// Campo de una linea de la captura. `aceptado` con Enter o al salir de el.
Rectangle {
    id: campo
    property string texto: ""
    property string pista: ""
    signal aceptado(string t)
    implicitHeight: 32
    radius: 6
    color: Tema.fondo
    border.width: 1
    border.color: letras.activeFocus ? Tema.acento : Tema.superficie
    onTextoChanged: if (!letras.activeFocus) letras.text = texto
    Component.onCompleted: letras.text = texto
    TextInput {
        id: letras
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Tema.texto
        selectionColor: Tema.acento
        selectByMouse: true
        font.family: Tema.fuente
        font.pixelSize: 13
        onEditingFinished: if (text !== campo.texto) campo.aceptado(text)
        Texto { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: campo.pista; tipo: "control"; tono: Tema.textoTenue }
    }
}
