import QtQuick
import qs.nucleo

// Boton de la tarjeta de musica: al pasar el raton, fondo amarillo; `activo`, icono amarillo.
Item {
    id: bm
    property string icono: ""
    property string texto: ""
    property string tam: "normal"
    property bool activo: false
    property real lado: 30
    signal pulsado
    readonly property real inclinacion: 0
    width: lado
    height: lado
    opacity: enabled ? 1 : 0.35
    Rectangle {
        anchors.fill: parent
        radius: 5
        color: Tema.alfa("#eeaa00", toca.containsMouse ? 0.6 : 0)
        Behavior on color { Tinte {} }
    }
    Icono {
        id: ic
        anchors.centerIn: parent
        text: bm.icono
        tam: bm.tam
        tono: bm.activo ? "#ffcc22" : "#ffffff"
        Behavior on tono { Tinte {} }
        Apriete { objetivo: ic; presionado: toca.pressed; minimo: 0.75 }
    }
    Suena { target: toca }
    MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bm.pulsado() }
    Globo { visible: toca.containsMouse; texto: bm.texto }
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, bm, () => bm.pulsado())
    Enfoque {}
}
