import QtQuick
import qs.nucleo

// Bloque oscuro translucido de osu! (WedgeBackground): detras de la ficha y de los filtros.
// Se aclara apenas de un lado y se desvanece del otro. `volteada`: se desvanece a la izquierda.
Forma {
    id: cuna
    property bool volteada: false
    radius: 10
    readonly property color claro: Qt.tint(Tema.alfa(Tema.fondo, 0.94), Tema.alfa(Tema.superficie2, 0.18))
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: cuna.volteada ? Tema.alfa(Tema.fondo, 0.6) : cuna.claro }
        GradientStop { position: cuna.volteada ? 0.3 : 0.7; color: Tema.alfa(Tema.fondo, 0.9) }
        GradientStop { position: 1.0; color: cuna.volteada ? cuna.claro : Tema.alfa(Tema.fondo, 0.6) }
    }
}
