import QtQuick
import qs.nucleo

// Barras que suben en ola, de izquierda a derecha, cada una con un rebote leve.
//   Ola { id: ola; cantidad: 10 }      height: alto * ola.en(index)      ola.repetir()
NumberAnimation {
    id: ola

    property int cantidad: 1
    property real avance: 0                 // segundos
    property real reparto: 0.32             // lo que tarda en salir la ultima
    function en(i) {
        const t = avance - reparto * i / Math.max(1, cantidad - 1);
        if (t <= 0) return 0;
        const w = 2 * Math.PI / 0.42, z = 0.7, wd = w * Math.sqrt(1 - z * z);
        return 1 - Math.exp(-z * w * t) * (Math.cos(wd * t) + z * w / wd * Math.sin(wd * t));
    }
    function repetir() { restart(); }

    target: ola
    property: "avance"
    from: 0
    to: reparto + 0.6
    duration: Movimiento.ms(to * 1000)
    running: true
}
