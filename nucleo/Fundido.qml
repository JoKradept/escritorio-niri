import QtQuick
import qs.nucleo

// Cambio de transparencia comun a todo:  Behavior on opacity { Fundido {} }
NumberAnimation {
    duration: Movimiento.fundido
    easing.type: Easing.OutQuint
}
