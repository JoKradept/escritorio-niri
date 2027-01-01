import QtQuick
import qs.nucleo

// Fondo del selector de modos de osu! (OpaqueBackground): gris con triangulos apenas visibles. En osu! se
// mueven; aqui quietos: casi no se notan y costaban 15 cuadros por segundo.
Rectangle {
    color: "#1e1e1e"
    Triangulos { anchors.fill: parent; semilla: "modos"; tono: "#0dffffff"; cantidad: 4 }
}
