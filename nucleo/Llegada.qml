import QtQuick
import qs.nucleo

// Entrada deslizante, para cualquier cosa que aparezca (las filas de la clasificacion de osu!):
//   Llegada { id: llegada; distancia: 60 }
//   transform: Translate { x: llegada.corrida }    opacity: llegada.opacidad
//   ... llegada.entrar(lugar)      lugar: 0, 1, 2... entre las que entran juntas
Resorte {
    id: llegada

    property real distancia: 20             // negativa: desde la izquierda
    property int escalon: 20                // ms entre una y la siguiente
    readonly property real corrida: distancia * valor
    readonly property real opacidad: Math.min(1, 9 * avance * avance)      // el primer tercio, en InQuad

    tipo: "agil"
    meta: 0

    function entrar(lugar) {
        saltar(1);
        arrancar();
        retraso = escalon / 1000 * Math.max(0, Math.min(14, lugar ?? 0));
    }
    // Lugar entre los hermanos que cumplan `marca` (nombre de una propiedad en true).
    function lugarDe(elemento, marca) {
        if (elemento.parent?.parent?.parent?.envuelve) elemento = elemento.parent.parent.parent;       // en una lista viva
        let n = 0;
        for (const h of elemento.parent ? elemento.parent.children : []) {
            if (h === elemento) break;
            if (h[marca] === true) n++;
        }
        return n;
    }
}
