import QtQuick
import qs.nucleo

// La raya blanca del modo elegido (ModeButtonLine de ToolbarRulesetSelector.cs): viaja al elegido con un
// rebote corto. `centro`: la mitad del boton elegido.
Rectangle {
    property real centro: 0
    x: centro - width / 2
    y: parent.height - 4
    width: 18
    height: 3
    radius: 1.5
    color: "#ffffff"
    // Con periodo 1.2 es OutElasticQuarter de osu!.
    Behavior on x { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutElastic; easing.period: 1.2 } }
}
