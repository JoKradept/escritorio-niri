import QtQuick
import QtQuick.Shapes
import qs.nucleo

// Boton redondo chiquito de solo icono (24 px), con globo de ayuda. `anillo` (0..1) dibuja
// alrededor un anillo que se va vaciando (p. ej. el tiempo que le queda a una notificacion);
// -1 = sin anillo. `giro` rota el icono (una flechita que se voltea).
Item {
    id: boton
    property string icono: ""
    property string ayuda: ""
    property real giro: 0
    property bool encima: toque.containsMouse
    property real anillo: -1
    property color tonoAnillo: Tema.panel.acento
    signal pulsado

    implicitWidth: 24
    implicitHeight: 24
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => boton.pulsado())

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Tema.alfa(Tema.texto, toque.pressed ? 0.2 : toque.containsMouse ? 0.12 : 0)
        Behavior on color { ColorAnimation { duration: Movimiento.ms(120) } }
    }
    Shape {
        visible: boton.anillo >= 0
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: Tema.alfa(Tema.texto, 0.1)
            strokeWidth: 2
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 11; radiusY: 11; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: boton.tonoAnillo
            strokeWidth: 2
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 11; radiusY: 11; startAngle: -90; sweepAngle: 360 * Math.max(0, boton.anillo) }
        }
    }
    Icono {
        anchors.centerIn: parent
        text: boton.icono
        tam: "chico"
        rotation: boton.giro
        Behavior on rotation { NumberAnimation { duration: Movimiento.ms(220); easing.type: Easing.OutCubic } }
        tono: boton.encima ? Tema.texto : Tema.panel.textoSuave
    }
    Suena { target: toque; tipo: "button" }
    MouseArea {
        id: toque
        anchors.fill: parent
        anchors.margins: -3
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: boton.pulsado()
    }
    Globo { visible: toque.containsMouse && boton.ayuda !== ""; texto: boton.ayuda }
    Enfoque {}
}
