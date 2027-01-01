import QtQuick

// Sombra o brillo de un rectangulo redondo, calculado: no pasa por una imagen como MultiEffect, y se ve igual.
//   Sombra { anchors.fill: caja; radio: caja.radius; difuso: 18; tono: "#8c000000" }     (debajo de la caja)
// `difuso`: hasta donde llega, el shadowBlur * 32 (o blurMax) de MultiEffect. Con `grosor`, solo la orilla.
// Ocupa mas que su tamano: por eso la figura va en un Item y no en el ShaderEffect.
Item {
    id: sombra
    property real radio: 0
    property real difuso: 18
    property real grosor: 0
    property color tono: "#000000"
    ShaderEffect {
        x: -margen
        y: -margen
        width: parent.width + 2 * margen
        height: parent.height + 2 * margen
        visible: sombra.tono.a > 0
        fragmentShader: Qt.resolvedUrl("sombras/sombra.frag.qsb")
        readonly property real margen: Math.ceil(sombra.difuso * 1.2)
        readonly property vector2d tamano: Qt.vector2d(sombra.width, sombra.height)
        readonly property real radio: Math.min(sombra.radio, sombra.width / 2, sombra.height / 2)
        readonly property real difuso: sombra.difuso
        readonly property real grosor: sombra.grosor
        readonly property color tono: sombra.tono
    }
}
