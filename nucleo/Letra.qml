import QtQuick
import qs.nucleo

// Texto con el tamano del codigo de osu! (`osu: 22`): Quicksand se ajusta para verse igual que Torus.
Texto {
    property real osu: 16
    property int peso: Font.Normal
    tono: Tema.texto
    font.pixelSize: Tema.letraOsu(osu)
    font.weight: peso
}
