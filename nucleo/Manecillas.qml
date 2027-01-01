import QtQuick
import qs.nucleo

// El reloj de manecillas de la barra de osu! (AnalogClockDisplay.cs). Cada segundo la manecilla brinca.
Rectangle {
    id: cara
    property date ahora
    property bool segundos: true
    readonly property real s: ahora.getSeconds() / 60
    readonly property real m: (ahora.getMinutes() + s) / 60
    readonly property real h: ((ahora.getHours() % 12) + m) / 12

    implicitWidth: 22
    implicitHeight: 22
    radius: 11
    color: "transparent"
    border { width: 2; color: "#ffffff" }

    component Mano: Rectangle {
        property real vuelta: 0             // 0..1
        property real grueso: 2.4
        property real atras: 1.2            // lo que asoma del otro lado del centro
        x: 11 - atras
        y: 11 - grueso / 2
        height: grueso
        radius: grueso / 2
        color: "#ffffff"
        border { width: 0.7; color: "#222222" }
        transform: Rotation { origin.x: atras; origin.y: grueso / 2; angle: vuelta * 360 - 90 }
    }
    Mano { vuelta: cara.h; width: 22 * 0.34 }
    Mano { vuelta: cara.m; width: 22 * 0.48 }
    Mano {
        visible: cara.segundos
        property real giro: cara.s
        vuelta: giro
        // Del 59 al 0 pasa de largo, sin regresar toda la vuelta.
        Behavior on giro { RotationAnimation { duration: Movimiento.ms(320); easing.type: Easing.OutElastic; direction: RotationAnimation.Numerical } }
        width: 22 * 0.66
        grueso: 1.7
        atras: 3.4
        color: "#ff99cc"
        border.width: 0
    }
    Rectangle { anchors.centerIn: parent; width: 2.4; height: 2.4; radius: 1.2; color: "#ffffff" }
    Rectangle { anchors.centerIn: parent; width: 1.7; height: 1.7; radius: 0.85; color: "#ff99cc" }
}
