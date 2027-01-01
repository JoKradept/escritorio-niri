import QtQuick
import qs.nucleo

// Barras que suben juntas, como las graficas de la ficha de osu! (RatingSpreadDisplay).
//   Ola { id: ola }      height: alto * ola.avance      ola.repetir()
NumberAnimation {
    id: ola

    property real avance: 0
    function repetir() { restart(); }

    target: ola
    property: "avance"
    from: 0
    to: 1
    duration: Movimiento.ms(300)
    easing.type: Easing.OutQuint
    running: true
}
