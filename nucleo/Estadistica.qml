import QtQuick
import qs.nucleo

// Dato con barrita arriba, como "Velocidad de aproximacion: 9" en osu! (StatisticDifficulty).
Item {
    id: dato
    property string etiqueta: ""
    property string texto: ""
    property real parte: 0                  // 0..1, lo que llena la barra
    property color tono: Tema.rosa

    property real llena: Math.max(0, Math.min(1, parte))
    Behavior on llena { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }

    implicitWidth: 81
    implicitHeight: 38

    Rectangle {
        width: parent.width
        height: 2
        radius: 1
        color: "#000000"
        Rectangle {
            width: parent.width * llena
            height: 2
            radius: 1
            color: dato.tono
        }
    }
    Letra { y: 4; width: parent.width; text: dato.etiqueta; osu: 14; peso: Font.Bold; font.letterSpacing: -0.3; tono: Tema.contenido }
    Letra { y: 19; width: parent.width; text: dato.texto; osu: 16; peso: Font.Medium }
}
