import QtQuick
import qs.nucleo

// Las barras que bailan con la musica alrededor de la galleta. `paso`: cambia en cada cuadro en que toca dibujar.
ShaderEffect {
    property real galleta: 420
    property double paso: 0
    onPasoChanged: Espectro.leer()
    Component.onCompleted: Espectro.usan++
    Component.onDestruction: Espectro.usan--

    anchors.centerIn: parent
    width: lado
    height: lado
    visible: Espectro.mats.length > 0
    blending: true
    // OsuLogo mide 504: las barras nacen a 0.48 del centro y una llena mide 600 (suelen llegar a la mitad).
    readonly property real radio: galleta * 0.48
    readonly property real largo: galleta * 1.19
    readonly property real lado: galleta * 2.2
    readonly property matrix4x4 nada: Qt.matrix4x4(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    readonly property var m: Espectro.mats
    property matrix4x4 b0: m[0] ?? nada
    property matrix4x4 b1: m[1] ?? nada
    property matrix4x4 b2: m[2] ?? nada
    property matrix4x4 b3: m[3] ?? nada
    property matrix4x4 b4: m[4] ?? nada
    property matrix4x4 b5: m[5] ?? nada
    property matrix4x4 b6: m[6] ?? nada
    property matrix4x4 b7: m[7] ?? nada
    property matrix4x4 b8: m[8] ?? nada
    property matrix4x4 b9: m[9] ?? nada
    property matrix4x4 b10: m[10] ?? nada
    property matrix4x4 b11: m[11] ?? nada
    property matrix4x4 b12: m[12] ?? nada
    fragmentShader: "sombras/barras.frag.qsb"
}
