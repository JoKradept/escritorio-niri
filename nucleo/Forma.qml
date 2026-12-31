import QtQuick
import QtQuick.Effects
import qs.nucleo

// Fondo inclinado a la derecha (paralelogramo, estilo osu!). Lo usan todos los controles.
// Solo se inclina el fondo: el contenido se pone encima, derecho.
// Tema.inclinacion = 0 lo vuelve un rectangulo normal.
Rectangle {
    id: forma

    property real inclinacion: Tema.inclinacion
    // Cuanto sale la forma por cada lado: los controles lo suman a su ancho.
    readonly property real sobra: Math.abs(inclinacion) * height / 2
    // Sombra oscura debajo (controles que flotan sobre una imagen, como en osu!).
    property bool sombra: false

    layer.enabled: sombra
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.55
        shadowBlur: 0.55
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 3
    }

    radius: Tema.radioForma
    antialiasing: true
    transform: Matrix4x4 {
        matrix: Qt.matrix4x4(1, -forma.inclinacion, 0, forma.inclinacion * forma.height / 2,
                             0, 1, 0, 0,
                             0, 0, 1, 0,
                             0, 0, 0, 1)
    }
}
