import QtQuick
import qs.nucleo

// Boton de la tarjeta de musica: al pasar el raton, fondo amarillo; `activo`, icono amarillo.
Item {
    id: bm
    property string icono: ""
    property string texto: ""
    property string tam: "grande"
    property bool activo: false
    property real lado: 30
    signal pulsado
    readonly property real inclinacion: 0
    width: lado
    height: lado
    opacity: enabled ? 1 : 0.35
    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Tema.alfa("#eeaa00", toca.containsMouse ? 0.6 : 0)
        Behavior on color { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
    }
    Rectangle { id: luz; anchors.fill: parent; radius: 8; color: "#ffcc22"; opacity: 0; visible: opacity > 0
        NumberAnimation on opacity { id: destello; running: false; from: 1; to: 0; duration: Movimiento.ms(800); easing.type: Easing.OutQuint } }
    Icono {
        id: ic
        anchors.centerIn: parent
        text: bm.icono
        tam: bm.tam
        tono: bm.activo ? "#ffcc22" : "#ffffff"
        Behavior on tono { ColorAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
    }
    Apriete { objetivo: bm; presionado: toca.pressed; minimo: 0.75 }
    Suena { target: toca }
    MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { destello.restart(); bm.pulsado(); } }
    Globo { visible: toca.containsMouse; texto: bm.texto }
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, bm, () => bm.pulsado())
    Enfoque {}
}
