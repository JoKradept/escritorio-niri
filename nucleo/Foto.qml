import QtQuick

// Imagen que llena un rectangulo de esquinas redondas, sin el recorte de ClippingRectangle (ese la pasa por
// otras dos imagenes). Lo que va dentro queda encima, sin recortar.
Item {
    id: marco
    property alias source: laImagen.source
    property alias sourceSize: laImagen.sourceSize
    property alias mipmap: laImagen.mipmap
    readonly property alias imagen: laImagen         // para usarla en otro ShaderEffect
    readonly property alias status: laImagen.status
    readonly property size medida: Qt.size(laImagen.implicitWidth, laImagen.implicitHeight)
    property real radio: 0
    property color color: "transparent"         // debajo, mientras carga o si es transparente
    Image { id: laImagen; visible: false; asynchronous: true; fillMode: Image.PreserveAspectCrop }
    // Que parte se ve para llenar w x h sin deformarse.
    function parte(w, h) {
        if (laImagen.status !== Image.Ready || h <= 0 || laImagen.implicitHeight <= 0) return Qt.vector2d(0, 0);
        const r = w / h * laImagen.implicitHeight / laImagen.implicitWidth;
        return r > 1 ? Qt.vector2d(1, 1 / r) : Qt.vector2d(r, 1);
    }
    ShaderEffect {
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("sombras/foto.frag.qsb")
        readonly property vector2d tamano: Qt.vector2d(width, height)
        readonly property vector2d recorte: marco.parte(width, height)
        readonly property real radio: marco.radio
        readonly property color base: marco.color
        readonly property var foto: laImagen
    }
}
