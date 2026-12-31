import QtQuick
import qs.nucleo

// Un numero que persigue a `meta` como un resorte. Es la base de todo el movimiento:
//   Resorte { id: ancho; meta: activo ? 24 : 0; tipo: "vivo" }      width: ancho.valor
// A diferencia de una animacion con duracion, si la meta cambia a medio camino sigue desde la
// velocidad que lleva: no hay tirones. Se calcula exacto en cada cuadro (sirve a 165 Hz).
FrameAnimation {
    id: resorte

    property real meta: 0
    property string tipo: "suave"               // ver Movimiento.tipos
    property real respuesta: Movimiento.tipos[tipo].respuesta
    property real freno: Movimiento.tipos[tipo].freno
    property bool animar: true                  // false: salta a la meta
    property real inicio: NaN                   // valor al crearse; por defecto, la meta (quieto)

    property real valor: 0
    property real velocidad: 0
    property bool lista: false
    property real precision: 0.001
    property real minimo: 0.0004                // lo mas chico que se nota, en sus unidades: mas cerca que eso ya llego
    property real retraso: 0                    // segundos que espera antes de salir (se gasta solo)

    running: false

    function poner(v) { lista = true; retraso = 0; velocidad = 0; valor = v; }
    function saltar(v) { running = false; poner(v); }
    // Empujon: sale con esa velocidad (unidades por segundo) y regresa a la meta. Recien creado no hace nada.
    function empujar(v) { if (!lista) return; velocidad += v; arrancar(); }
    // Sin animaciones ya esta en la meta: asi tampoco se queda a medias quien hizo saltar() antes.
    function arrancar() { if (!Movimiento.anima) { saltar(meta); return; } afinar(); running = true; }
    function afinar() {
        precision = Math.max(minimo, 0.0008 * (Math.abs(meta - valor) + Math.abs(velocidad) * respuesta / 6));
    }

    onMetaChanged: {
        if (isNaN(meta)) return;
        if (!lista) valor = isNaN(inicio) || !Movimiento.anima ? meta : inicio;
        else if (!animar || !Movimiento.anima) saltar(meta);
        else { retraso = 0; arrancar(); }
    }
    Component.onCompleted: {
        if (lista) return;
        lista = true;
        if (isNaN(inicio) || !Movimiento.anima) valor = meta;
        else { valor = inicio; arrancar(); }
    }

    onTriggered: avanzar(frameTime)
    function avanzar(cuadro) {
        // Si un cuadro se atora, avanza poco en vez de aparecer al final.
        let t = Math.min(cuadro, 0.05) * Movimiento.velocidad;
        if (t <= 0) return;
        if (retraso > 0) {
            retraso -= t;
            if (retraso >= 0) return;
            t = -retraso;               // lo que sobro de este cuadro ya cuenta
            retraso = 0;
        }
        const w = 2 * Math.PI / respuesta, x = valor - meta, v = velocidad;
        let nx, nv;
        if (freno < 1) {
            const wd = w * Math.sqrt(1 - freno * freno), a = freno * w, b = (v + a * x) / wd;
            const e = Math.exp(-a * t), c = Math.cos(wd * t), s = Math.sin(wd * t);
            nx = e * (x * c + b * s);
            nv = e * ((b * wd - a * x) * c - (x * wd + a * b) * s);
        } else {
            const e = Math.exp(-w * t), b = v + w * x;
            nx = (x + b * t) * e;
            nv = (v - w * b * t) * e;
        }
        if (Math.abs(nx) < precision && Math.abs(nv) * respuesta < precision * 8) { saltar(meta); return; }
        velocidad = nv;
        valor = meta + nx;
    }
}
