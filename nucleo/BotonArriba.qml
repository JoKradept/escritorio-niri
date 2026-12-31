import QtQuick
import qs.nucleo

// Boton de la barra de arriba de osu!, con sus medidas (ToolbarButton.cs): 42 x 42, un recuadro que se
// aclara con el raton encima, carmin si lo suyo esta abierto, y el rotulo que sale debajo de la barra.
//   BotonArriba { icono: "󰢻"; texto: "ajustes"; detalle: "cambia el escritorio"; atajo: "Super+O"; onPulsado: ... }
// La usan la barra de tareas y la cabecera del menu de aplicaciones.
Item {
    id: boton

    property string icono: ""
    property string texto: ""
    property string detalle: ""
    property string atajo: ""
    property bool activo: false
    property bool conRaya: false            // el activo lleva raya en vez de carmin (los modos)
    property real nivel: -1                 // 0..1: barrita junto al icono, como la del volumen
    property int cuenta: 0
    property color tono: "#ffffff"          // del icono, activo
    property color tonoReposo: "#ffffff"    // y si no
    readonly property alias encima: area.containsMouse
    signal pulsado

    implicitWidth: nivel >= 0 ? 54 : 42
    implicitHeight: 42

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 6
        color: "#cd1d47"                    // Carmine al 70 %, sumado al gris de la barra
        opacity: boton.activo && !boton.conRaya ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 6
        color: Qt.rgba(1, 1, 1, 0.24)
        opacity: area.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(area.containsMouse ? 300 : 200); easing.type: Easing.OutQuint } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 6
        id: destello
        color: Qt.rgba(1, 1, 1, 0.39)
        opacity: 0
        NumberAnimation { id: apagarse; target: destello; property: "opacity"; from: 1; to: 0; duration: Movimiento.ms(800); easing.type: Easing.OutQuint }
    }

    Row {
        anchors.centerIn: parent
        spacing: 6
        Icono {
            anchors.verticalCenter: parent.verticalCenter
            text: boton.icono
            tam: "grande"
            tono: boton.activo ? boton.tono : boton.tonoReposo
            Behavior on tono { Tinte {} }
        }
        Rectangle {
            visible: boton.nivel >= 0
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 20
            radius: 1.5
            color: Qt.rgba(1, 1, 1, 0.25)
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * Math.max(0, Math.min(1, boton.nivel))
                radius: 1.5
                color: "#ffffff"
                Behavior on height { NumberAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
            }
        }
    }

    // La raya de los modos: crece desde el centro.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: Math.max(0, raya.valor)
        height: 3
        radius: 1.5
        color: "#ffffff"
        visible: width > 0.5
        Resorte { id: raya; meta: boton.conRaya && boton.activo ? 24 : 0; tipo: "vivo" }
    }
    Numerito { cuenta: boton.cuenta }

    Suena { target: area; tipo: boton.conRaya ? "tabselect" : "default" }
    MouseArea {
        id: area
        property bool callada: false        // tras el clic el rotulo se va, hasta volver a entrar
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: callada = false
        onClicked: { callada = true; apagarse.restart(); boton.pulsado(); }
    }
    RotuloArriba { titulo: boton.texto; detalle: boton.detalle; atajo: boton.atajo; mostrar: area.containsMouse && !area.callada && boton.texto !== "" }
}
