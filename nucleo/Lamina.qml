import QtQuick
import qs.nucleo

// Paralelogramo de color solido con triangulos de osu! subiendo despacio, recortados a su forma.
// Es el fondo de BotonAncho y Casillas.
Rectangle {
    id: lamina

    property color tono: Tema.morado
    property string semilla: ""
    property real inclinacion: Tema.inclinacion
    property real fuerza: 0.45              // que tanto se notan los triangulos

    radius: Tema.radioForma
    color: tono
    antialiasing: true
    transform: Matrix4x4 {
        matrix: Qt.matrix4x4(1, -lamina.inclinacion, 0, lamina.inclinacion * lamina.height / 2,
                             0, 1, 0, 0,
                             0, 0, 1, 0,
                             0, 0, 0, 1)
    }
    Triangulos {
        anchors.fill: parent
        radio: lamina.radius
        semilla: lamina.semilla
        tono: Tema.alfa(Qt.lighter(lamina.tono, 1.45), lamina.fuerza)
        mover: true
    }
}
