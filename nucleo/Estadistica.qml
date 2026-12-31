import QtQuick
import qs.nucleo

// Dato con barrita arriba, como "Velocidad de aproximacion: 9" en osu! (StatisticDifficulty).
Item {
    id: dato
    property string etiqueta: ""
    property string texto: ""
    property real parte: 0                  // 0..1, lo que llena la barra
    property color tono: Tema.rosa

    implicitWidth: 80
    implicitHeight: 38

    Rectangle {
        width: parent.width
        height: 2
        radius: 1
        color: "#000000"
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, llena.valor))
            height: 2
            radius: 1
            color: dato.tono
            Behavior on color { Tinte {} }
            Resorte { id: llena; meta: dato.parte; tipo: "seco"; respuesta: 0.3 }
        }
    }
    Letra { y: 4; width: parent.width; text: dato.etiqueta; osu: 14; peso: Font.Bold; tono: Tema.contenido }
    Letra { y: 19; width: parent.width; text: dato.texto; osu: 16; peso: Font.Medium }
}
