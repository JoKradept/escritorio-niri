import QtQuick
import qs.nucleo

// Boton de la barra de arriba de osu!, con sus medidas (ToolbarButton.cs): 40 x 40, un recuadro que se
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
    property bool modo: false               // de Modos: el activo no va en carmin (lleva la raya)
    property string numero: ""              // junto al icono (el volumen, la bateria); mide siempre lo de "100"
    property int cuenta: 0
    property color tono: "#ffffff"          // del icono, activo
    property color tonoReposo: "#ffffff"    // y si no
    readonly property alias encima: area.containsMouse
    signal pulsado

    implicitWidth: numero !== "" ? 46 + cien.advanceWidth : 40
    implicitHeight: 40
    readonly property int pie: modo ? 5 : 3

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        anchors.bottomMargin: boton.pie
        radius: 6
        color: "#cd1d47"                    // Carmine al 70 %, sumado al gris de la barra
        opacity: boton.activo && !boton.modo ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        anchors.bottomMargin: boton.pie
        radius: 6
        color: Qt.rgba(1, 1, 1, 0.24)
        opacity: area.containsMouse ? 1 : 0
        Behavior on opacity { Senalado { encima: area.containsMouse } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        anchors.bottomMargin: boton.pie
        radius: 6
        id: destello
        color: Qt.rgba(1, 1, 1, 0.39)
        opacity: 0
        NumberAnimation { id: apagarse; target: destello; property: "opacity"; from: 1; to: 0; duration: Movimiento.ms(800); easing.type: Easing.OutQuint }
    }

    Row {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (3 - boton.pie) / 2 + 1
        spacing: 5
        Icono {
            anchors.verticalCenter: parent.verticalCenter
            text: boton.icono
            tam: "grande"
            tono: boton.activo ? boton.tono : boton.tonoReposo
        }
        Letra {
            visible: boton.numero !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: cien.advanceWidth
            text: boton.numero
            osu: 16
            peso: Font.DemiBold
            tono: boton.activo ? boton.tono : boton.tonoReposo
            TextMetrics { id: cien; text: "100"; font.family: Tema.fuente; font.pixelSize: Tema.letraOsu(16); font.weight: Font.DemiBold }
        }
    }

    Numerito { cuenta: boton.cuenta }

    Suena { target: area; tipo: boton.modo ? "tabselect" : "default" }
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
