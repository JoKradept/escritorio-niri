import QtQuick

// Recorte redondo, como ClippingRectangle de Quickshell (usa su shader) pero con la orilla suave tambien
// inclinado o agrandado: la mascara se lee suavizada y lleva 1 px transparente alrededor, porque lo que
// termina justo en la orilla de su imagen sale en escalones.
Item {
    id: recorte
    property alias radius: mascara.radius
    property alias color: dibujo.backgroundColor
    default property alias contenido: adentro.data

    Item {
        id: marco
        anchors.fill: parent
        anchors.margins: -1
        visible: false
        layer.enabled: true
        layer.smooth: true
        Rectangle { id: mascara; anchors.fill: parent; anchors.margins: 1; color: "#ff0000" }
    }
    Item {
        id: caja
        anchors.fill: marco
        Item { id: adentro; anchors.fill: parent; anchors.margins: 1 }
    }
    ShaderEffectSource { id: imagen; sourceItem: caja; hideSource: true }
    ShaderEffect {
        id: dibujo
        anchors.fill: marco
        fragmentShader: "qrc:/Quickshell/Widgets/shaders/cliprect.frag.qsb"
        property color backgroundColor: "white"
        property color borderColor: "transparent"
        property var rect: marco
        property ShaderEffectSource content: imagen
    }
}
