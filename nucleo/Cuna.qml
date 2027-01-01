import QtQuick
import qs.nucleo

// Bloque oscuro translucido de osu! (WedgeBackground): detras de la ficha y de los filtros.
// Apenas mas claro de un lado; el ultimo 30 % se desvanece. `volteada`: se desvanece a la izquierda.
// `borde`: la orilla derecha de la columna en lo alto de la pantalla; con ella se acomoda sola y su orilla
// izquierda queda fuera. `enY`: donde empieza en la pantalla; `parte`: que tanto del ancho ocupa.
Forma {
    id: cuna
    property bool volteada: false
    property real borde: 0
    property real enY: y
    property real parte: 1
    Binding on x { when: cuna.borde > 0; value: -16 - Tema.inclinacion * (cuna.enY + cuna.height / 2) }
    Binding on width { when: cuna.borde > 0; value: (cuna.borde + 16) * cuna.parte }
    radius: 10
    readonly property color claro: Tema.alfa(Qt.rgba(Tema.fondo.r + Tema.superficie2.r * 0.056, Tema.fondo.g + Tema.superficie2.g * 0.056, Tema.fondo.b + Tema.superficie2.b * 0.056, 1), 0.9)
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: cuna.volteada ? Tema.alfa(Tema.fondo, 0.6) : cuna.claro }
        GradientStop { position: cuna.volteada ? 0.3 : 0.6; color: Tema.alfa(Tema.fondo, 0.9) }
        GradientStop { position: cuna.volteada ? 0.4 : 0.7; color: Tema.alfa(Tema.fondo, 0.9) }
        GradientStop { position: 1; color: cuna.volteada ? cuna.claro : Tema.alfa(Tema.fondo, 0.6) }
    }
}
