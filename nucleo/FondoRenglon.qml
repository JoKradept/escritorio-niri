import QtQuick
import qs.nucleo

// Fondo de un control de los ajustes de osu! (FormControlBackground): con el raton encima se
// oscurece hacia arriba y le sale la orilla; con el teclado, orilla brillante; al cambiar, un destello.
Rectangle {
    id: fondo
    readonly property Colores tinta: Tema.coloresDe(fondo)
    property bool encima: false
    property bool enfocado: false
    property bool apagado: false
    function destello() { luz.tono = fondo.tinta.oscuro2; brillo.duration = Movimiento.ms(800); brillo.restart(); }
    function error() { luz.tono = "#ff0000"; brillo.duration = Movimiento.ms(200); brillo.restart(); }

    readonly property color quieto: apagado ? fondo.tinta.fondoMedio : fondo.tinta.renglon
    readonly property bool vivo: !apagado && (encima || enfocado)
    radius: 5
    border.width: 2.5
    border.color: apagado ? quieto : enfocado ? fondo.tinta.acento : encima ? fondo.tinta.orilla : quieto
    Behavior on border.color { Cambio {} }
    gradient: Gradient {
        GradientStop { position: 0; color: fondo.vivo ? fondo.tinta.fondo : fondo.quieto; Behavior on color { Cambio {} } }
        GradientStop { position: 1; color: !fondo.vivo ? fondo.quieto : fondo.enfocado ? fondo.tinta.oscuro3 : fondo.tinta.oscuro4; Behavior on color { Cambio {} } }
    }
    Rectangle {
        id: luz
        property color tono: fondo.tinta.oscuro2
        anchors.fill: parent
        anchors.margins: 2.5
        radius: 3
        opacity: 0
        visible: opacity > 0
        gradient: Gradient {
            GradientStop { position: 0; color: Tema.alfa(luz.tono, 0) }
            GradientStop { position: 1; color: luz.tono }
        }
        NumberAnimation { id: brillo; target: luz; property: "opacity"; from: 1; to: 0; easing.type: Easing.OutQuint }
    }
}
