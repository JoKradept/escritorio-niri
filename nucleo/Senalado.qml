import QtQuick
import qs.nucleo

// Luz bajo el raton de los botones de la barra de osu! (ToolbarButton): entra en 300 ms y se va en 200.
//   Behavior on opacity { Senalado { encima: area.containsMouse } }
NumberAnimation {
    property bool encima
    duration: Movimiento.ms(encima ? 300 : 200)
    easing.type: encima ? Easing.OutQuint : Easing.OutQuad
}
