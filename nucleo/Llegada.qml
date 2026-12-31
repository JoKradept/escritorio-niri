import QtQuick
import qs.nucleo

// Entrada deslizante con cascada, para cualquier cosa que aparezca:
//   Llegada { id: llegada; distancia: 60 }
//   transform: Translate { x: llegada.corrida }    opacity: llegada.opacidad
//   ... llegada.entrar(lugar)      lugar: 0, 1, 2... entre las que entran juntas
Resorte {
    id: llegada

    property real distancia: 60             // negativa: desde la izquierda
    property int escalon: 38                // ms entre una y la siguiente
    readonly property real corrida: distancia * valor
    readonly property real opacidad: Math.max(0, Math.min(1, (1 - valor) * 1.7))

    tipo: "amplio"
    meta: 0

    function entrar(lugar) {
        saltar(1);
        // Cada vez mas seguidas: la fila se siente como una ola y no como un metronomo.
        retraso = escalon / 1000 * Math.pow(Math.max(0, Math.min(14, lugar ?? 0)), 0.85);
        arrancar();
    }
    // Lugar entre los hermanos que cumplan `marca` (nombre de una propiedad en true).
    function lugarDe(elemento, marca) {
        let n = 0;
        for (const h of elemento.parent ? elemento.parent.children : []) {
            if (h === elemento) break;
            if (h[marca] === true) n++;
        }
        return n;
    }
}
