import QtQuick
import qs.nucleo

// Boton de la barra de arriba de osu!, con sus medidas (ToolbarButton.cs): 40 x 40, un recuadro que se
// aclara con el raton encima, carmin si lo suyo esta abierto, y el rotulo que sale debajo de la barra.
//   BotonArriba { icono: "󰢻"; texto: "ajustes"; detalle: "cambia el escritorio"; atajo: "Super+O"; onPulsado: ... }
// La usan la barra de tareas y la cabecera del menu de aplicaciones.
Item {
    id: boton

    property string icono: ""
    // La letra de iconos dibuja unos mas grandes que otros: se mide el dibujo y todos quedan con 18 en su lado mayor.
    property real escala: 18 / Math.max(1, dibujo.width, dibujo.height)
    readonly property rect dibujo: medida.tightBoundingRect
    TextMetrics { id: medida; text: boton.icono; font: pinta.font }
    FontMetrics { id: renglon; font: pinta.font }
    property string texto: ""
    property string detalle: ""
    property string atajo: ""
    property bool activo: false
    property bool modo: false               // de Modos: el activo no va en carmin (lleva la raya)
    property string numero: ""              // junto al icono (la bateria); mide siempre lo de `molde`
    property string molde: "100"
    property real nivel: -1                 // 0..1: barrita junto al icono, como la del volumen en osu!
    property int cuenta: 0
    property color tono: "#ffffff"          // del icono, activo
    property color tonoReposo: "#ffffff"    // y si no
    readonly property alias encima: area.containsMouse
    signal pulsado
    signal otroClic(string cual)            // "derecho" | "rueda"

    implicitWidth: numero !== "" ? 46 + cien.advanceWidth : nivel >= 0 ? 53 : 40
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
        anchors.horizontalCenterOffset: boton.nivel >= 0 ? -1.3 : 0
        anchors.verticalCenterOffset: (3 - boton.pie) / 2 + 1
        spacing: boton.nivel >= 0 ? 7.5 : 5
        Icono {
            anchors.verticalCenter: parent.verticalCenter
            text: boton.icono
            id: pinta
            // Centrado por su dibujo, no por su renglon.
            transform: Translate {
                x: (medida.advanceWidth / 2 - boton.dibujo.x - boton.dibujo.width / 2) * boton.escala
                y: (renglon.height / 2 - renglon.ascent - boton.dibujo.y - boton.dibujo.height / 2) * boton.escala
            }
            scale: boton.escala
            tam: "grande"
            tono: boton.activo ? boton.tono : boton.tonoReposo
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
        Letra {
            visible: boton.numero !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: cien.advanceWidth
            text: boton.numero
            osu: 16
            peso: Font.DemiBold
            tono: boton.activo ? boton.tono : boton.tonoReposo
            TextMetrics { id: cien; text: boton.molde; font.family: Tema.fuente; font.pixelSize: Tema.letraOsu(16); font.weight: Font.DemiBold }
        }
    }

    Numerito { cuenta: boton.cuenta }

    Suena { target: area; tipo: boton.modo ? "tabselect" : "default" }
    MouseArea {
        id: area
        property bool callada: false        // tras el clic el rotulo se va, hasta volver a entrar
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onEntered: callada = false
        onClicked: e => {
            callada = e.button === Qt.LeftButton;
            apagarse.restart();
            if (callada) boton.pulsado(); else boton.otroClic(e.button === Qt.RightButton ? "derecho" : "rueda");
        }
    }
    RotuloArriba { titulo: boton.texto; detalle: boton.detalle; atajo: boton.atajo; mostrar: area.containsMouse && !area.callada && boton.texto !== "" }
}
