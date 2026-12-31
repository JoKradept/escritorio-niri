import QtQuick
import qs.nucleo

// Capa de afuera del relieve de osu!: normal arriba y clara abajo. Encima va la pieza, un
// Tema.huecoRelieve mas chica y con radio Tema.radioDentro(radio, Tema.huecoRelieve).
Forma {
    id: relieve

    property bool encima: false             // raton encima: se aclara
    property color arriba: Tema.superficie
    property color abajo: Tema.degradadoRelieve(encima)
    Behavior on abajo { Tinte {} }

    gradient: Gradient {
        GradientStop { position: 0.0; color: relieve.arriba }
        GradientStop { position: 1.0; color: relieve.abajo }
    }
}
