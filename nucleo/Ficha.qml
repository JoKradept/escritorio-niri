import QtQuick
import qs.nucleo

// Bloque elegible estilo osu! (como las fichas GREAT / OK): relleno suave y, si esta
// elegido, borde brillante del tono. `inclinacion: 0` para cosas que deben ser rectas
// (p. ej. los monitores del esquema). Contenido encima, con los margenes de quien la usa.
Item {
    id: ficha

    property color tono: Tema.acento
    property bool elegida: false
    property bool pulsable: true
    property real relleno: Tema.fichaRelleno    // que tan lleno va el elegido (1: solido)
    property real radio: Tema.radioForma
    property alias inclinacion: fondo.inclinacion
    readonly property alias encima: area.containsMouse
    readonly property alias pulsando: area.pressed
    default property alias contenido: capa.data
    signal pulsada

    // Solo las pulsables: los monitores del esquema se arrastran y no deben brincar.
    onElegidaChanged: if (elegida && pulsable) efecto.brincar()
    Apriete { id: efecto; objetivo: ficha; presionado: ficha.pulsable && area.pressed }

    Forma {
        id: fondo
        anchors.fill: parent
        radius: ficha.radio
        color: ficha.elegida ? Tema.alfa(ficha.tono, ficha.relleno)
                             : (area.containsMouse ? Tema.superficie2 : Tema.superficie)
        border.width: ficha.elegida ? Tema.fichaBorde * 1.4 : 1
        border.color: ficha.elegida ? ficha.tono : (area.containsMouse ? Tema.borde : Tema.superficie2)
        Behavior on color { Tinte {} }
        Behavior on border.color { Tinte {} }
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: ficha.pulsable
        hoverEnabled: ficha.pulsable
        cursorShape: Qt.PointingHandCursor
        onClicked: ficha.pulsada()
    }
    Item {
        id: capa
        anchors.fill: parent
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, ficha, () => { ficha.pulsada(); })
    Enfoque {}
}
