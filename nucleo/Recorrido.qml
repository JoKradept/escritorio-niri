import QtQuick
import qs.nucleo

// Desplazamiento suave de una lista: `meta` es a donde va y `valor` donde va.
//   Recorrido { id: rec; maximo: tope }     onWheel: r => rec.rueda(r)     contentY: rec.valor
// Cada muesca suma sobre la velocidad que ya lleva, asi que girar seguido se siente continuo.
Resorte {
    id: recorrido

    property real minimo: 0
    property real maximo: 0
    property real porMuesca: 70             // px por paso de la rueda
    property real finura: 1                 // multiplicador del touchpad

    fisico: true
    respuesta: 0.33

    function sujetar(y) { return Math.max(minimo, Math.min(maximo, y)); }
    function mover(d) { meta = sujetar(meta + d); }
    // Rueda por pasos: multiplos de 120, aunque traiga pixeles (hay ratones que mandan 120 y
    // 15 px a la vez). Si no, touchpad o rueda fina.
    function rueda(r) {
        Paneles.rodado = Date.now();
        const pasos = r.angleDelta.y !== 0 && r.angleDelta.y % 120 === 0;
        mover(-(pasos || r.pixelDelta.y === 0 ? r.angleDelta.y / 120 * porMuesca : r.pixelDelta.y * finura));
    }
}
