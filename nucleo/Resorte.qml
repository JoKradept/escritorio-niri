import QtQuick
import qs.nucleo

// Un numero que va hacia `meta` con las curvas de osu!. Es la base de todo el movimiento:
//   Resorte { id: ancho; meta: activo ? 24 : 0; tipo: "vivo" }      width: ancho.valor
// Va en OutQuint durante `dura` (con `rebote`, en OutElastic); si la meta cambia a medio camino, sale de donde iba.
// Con `fisico` si es un resorte (respuesta y freno): conserva la velocidad. Es para lo que sigue a la mano o a la
// mano y para los empujones.
FrameAnimation {
    id: resorte

    property real meta: 0
    property string tipo: "suave"               // ver Movimiento.tipos
    property real dura: Movimiento.tipos[tipo]  // ms
    property real rebote: 0                     // periodo de OutElastic: 0.6 es OutElasticHalf; 0: OutQuint
    property real decae: 0                      // mas de 0: se acerca a la meta esa parte por ms (el desplazamiento de osu!)
    property bool completo: false               // true: alguien lee `avance`; no termina antes
    property bool fisico: false
    property real respuesta: 0.3                // segundos que tarda en ir y volver una vez
    property real freno: 1                      // 1: llega sin pasarse; menos: rebota
    property bool animar: true                  // false: salta a la meta
    property real inicio: NaN                   // valor al crearse; por defecto, la meta (quieto)

    property real valor: 0
    property real avance: 1                     // 0..1: cuanto de `dura` lleva
    property real velocidad: 0
    property real salida: 0                     // de donde salio
    property bool empujado: false
    property bool lista: false
    property real precision: 0.001
    property real minimo: 0.0004                // lo mas chico que se nota, en sus unidades: mas cerca que eso ya llego
    property real retraso: 0                    // segundos que espera antes de salir (se gasta solo)

    running: false

    function poner(v) { lista = true; retraso = 0; velocidad = 0; empujado = false; avance = 1; valor = v; }
    function saltar(v) { running = false; poner(v); }
    // Empujon: sale con esa velocidad (unidades por segundo) y regresa a la meta. Recien creado no hace nada.
    function empujar(v) { if (!lista) return; arrancar(); velocidad += v; empujado = true; afinar(); }
    // Sin animaciones ya esta en la meta: asi tampoco se queda a medias quien hizo saltar() antes.
    function arrancar() { if (!Movimiento.anima) { saltar(meta); return; } salida = valor; avance = 0; empujado = false; afinar(); running = true; }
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
        if (decae > 0) {
            valor = meta + (valor - meta) * Math.exp(-decae * t * 1000);
            if (Math.abs(valor - meta) < 0.1) saltar(meta);
            return;
        }
        if (!fisico && !empujado) {
            avance = Math.min(1, avance + t * 1000 / Math.max(1, dura));
            if (avance >= 1) { saltar(meta); return; }
            const f = rebote > 0 ? Math.pow(2, -10 * avance) * Math.cos(2 * Math.PI * avance / rebote) : Math.pow(1 - avance, 5);
            valor = meta + (salida - meta) * f;
            // El ultimo quinto de OutQuint ya no se nota, y cada cuadro redibuja la ventana.
            if (rebote <= 0 && !completo && Math.abs(valor - meta) < Math.max(minimo, 0.0004 * Math.abs(salida - meta))) saltar(meta);
            return;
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
