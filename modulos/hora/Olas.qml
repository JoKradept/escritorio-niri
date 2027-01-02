import QtQuick
import qs.nucleo

// Las cuatro olas de osu! (WaveContainer.cs) y, detras de ellas, lo de adentro: suben juntas y al irse bajan.
Item {
    id: olas
    property bool dentro: false             // false: se van
    property Colores tinta
    default property alias piezas: cuerpo.data
    readonly property real u: height / 768

    clip: true
    property bool lista: false
    Component.onCompleted: lista = true
    readonly property bool sube: lista && dentro

    component Ola: Rectangle {
        property real llega
        property bool derecha: false
        property real va: olas.sube ? 1 : 0
        Behavior on va { NumberAnimation { duration: Movimiento.ms(olas.sube ? 800 : 500); easing.type: olas.sube ? Easing.OutSine : Easing.InSine } }
        x: derecha ? olas.width - width : 0
        y: olas.height + (llega * olas.u - olas.height) * va
        width: olas.width * 1.5
        height: olas.height * 1.5
        transformOrigin: derecha ? Item.TopRight : Item.TopLeft
        antialiasing: true
        visible: va > 0 && cuerpo.y > 0     // con lo de adentro en su lugar ya no se ven
    }
    Ola { rotation: 13; llega: -930; color: olas.tinta.orilla }
    Ola { rotation: -7; llega: -560; derecha: true; color: olas.tinta.luz3 }
    Ola { rotation: 4; llega: -390; color: olas.tinta.oscuro4 }
    Ola { rotation: -2; llega: -220; derecha: true; color: olas.tinta.oscuro3 }

    Item {
        id: cuerpo
        property real baja: olas.sube ? 0 : 2
        Behavior on baja { NumberAnimation { duration: Movimiento.ms(olas.sube ? 800 : 500); easing.type: olas.sube ? Easing.OutQuint : Easing.InQuad } }
        y: Math.round(baja * olas.height)
        width: olas.width
        height: olas.height
        visible: y < olas.height
    }
}
