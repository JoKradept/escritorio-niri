import QtQuick
import QtQuick.Shapes
import qs.nucleo

// Hexagono acostado (puntas a izquierda y derecha), como el de los iconos de mods en osu!.
// El contenido (icono, codigo) se pone encima, centrado.
Item {
    id: hexagono

    property color relleno: "transparent"
    property color borde: "transparent"
    property real grosor: 1.5
    default property alias contenido: capa.data

    implicitWidth: 40
    implicitHeight: 30

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: hexagono.relleno
            strokeColor: hexagono.borde
            strokeWidth: hexagono.grosor
            joinStyle: ShapePath.RoundJoin
            readonly property real m: hexagono.grosor / 2
            readonly property real w: hexagono.width
            readonly property real h: hexagono.height
            startX: w * 0.25; startY: m
            PathLine { x: hexagono.width * 0.75; y: hexagono.grosor / 2 }
            PathLine { x: hexagono.width - hexagono.grosor / 2; y: hexagono.height / 2 }
            PathLine { x: hexagono.width * 0.75; y: hexagono.height - hexagono.grosor / 2 }
            PathLine { x: hexagono.width * 0.25; y: hexagono.height - hexagono.grosor / 2 }
            PathLine { x: hexagono.grosor / 2; y: hexagono.height / 2 }
            PathLine { x: hexagono.width * 0.25; y: hexagono.grosor / 2 }
        }
    }
    Item {
        id: capa
        anchors.fill: parent
    }
}
