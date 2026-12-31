import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Campo para escribir una contrasena: puntos, y un ojo para verla. `secreto: false` la muestra siempre.
Item {
    id: campo

    property alias texto: entrada.text
    property string pista: "Contraseña"
    property bool secreto: true
    property bool ver: false
    property real inclinacion: Tema.inclinacion
    property real letra: Tema.tipos.opcion.tam + 2
    property bool ocupado: false        // esperando respuesta: no deja escribir
    readonly property alias escribiendo: entrada.activeFocus
    signal aceptado

    function enfocar() { entrada.forceActiveFocus(); }
    function limpiar() { entrada.clear(); ver = false; }

    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: 48

    Forma {
        anchors.fill: parent
        inclinacion: campo.inclinacion
        color: Tema.fondoAlto
        border.width: entrada.activeFocus ? Tema.fichaBorde : 0
        border.color: Tema.rosa
    }
    Teclas { target: entrada }
    TextInput {
        id: entrada
        activeFocusOnTab: true
        anchors.left: parent.left
        anchors.right: ojo.left
        anchors.leftMargin: campo.inclinacion === 0 ? 10 : 20
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        color: Tema.texto
        opacity: campo.ocupado ? 0.5 : 1
        readOnly: campo.ocupado
        selectionColor: Tema.alfa(Tema.rosa, 0.45)
        font.family: Tema.fuente
        font.pixelSize: campo.letra
        font.letterSpacing: echoMode === TextInput.Password ? 3 : 0
        echoMode: campo.secreto && !campo.ver ? TextInput.Password : TextInput.Normal
        passwordCharacter: "●"
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        clip: true
        onAccepted: campo.aceptado()
        Texto {
            visible: entrada.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: campo.pista
            tipo: "opcion"
            font.pixelSize: campo.letra
            font.weight: Font.Normal
            tono: Tema.textoTenue
        }
    }
    Icono {
        id: ojo
        visible: campo.secreto
        anchors.right: parent.right
        anchors.rightMargin: campo.inclinacion === 0 ? 10 : 18
        anchors.verticalCenter: parent.verticalCenter
        width: campo.secreto ? implicitWidth : 0
        text: campo.ver ? "󰈈" : "󰈉"
        tam: "grande"
        tono: zona.containsMouse ? Tema.texto : Tema.textoTenue
        Suena { target: zona }
        MouseArea {
            id: zona
            anchors.fill: parent
            anchors.margins: -8
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { campo.ver = !campo.ver; campo.enfocar(); }
        }
    }
}
