import QtQuick
import qs.nucleo

// Cambio de color comun a todo:  Behavior on color { Tinte {} }
ColorAnimation {
    duration: Movimiento.color
    easing.type: Easing.OutQuint
}
