import QtQuick
import qs.nucleo

// Sacudida de osu! (DrawableExtensions.Shake): 8 px a cada lado, 80 ms por ida.
//   Sacudida { id: golpe }     x: 100 + golpe.valor     golpe.sacudir()
SequentialAnimation {
    id: golpe
    property real valor: 0
    function sacudir() { if (Movimiento.anima) restart(); }
    NumberAnimation { target: golpe; property: "valor"; to: 8; duration: Movimiento.ms(40); easing.type: Easing.OutSine }
    NumberAnimation { target: golpe; property: "valor"; to: -8; duration: Movimiento.ms(80); easing.type: Easing.InOutSine }
    NumberAnimation { target: golpe; property: "valor"; to: 8; duration: Movimiento.ms(80); easing.type: Easing.InOutSine }
    NumberAnimation { target: golpe; property: "valor"; to: -8; duration: Movimiento.ms(80); easing.type: Easing.InOutSine }
    NumberAnimation { target: golpe; property: "valor"; to: 0; duration: Movimiento.ms(40); easing.type: Easing.InSine }
}
