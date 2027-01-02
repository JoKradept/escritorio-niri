pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// La escala unica del volumen: el general, el de cada aplicacion y los sonidos del escritorio. 0 es silencio, 1 % apenas
// se oye (-34 dB) y 100 % es el maximo de ese control; en medio, cada punto cambia los mismos dB. Empieza en -34 porque
// el control de unos audifonos USB acaba en -35. (PipeWire usa p^3: a 20 % ya son -42 dB y no se oye nada.)
// En una salida, 100 % es el maximo seguro: si algo (otro programa) la deja mas arriba, se regresa.
// El nivel de un microfono va tal cual.
//   Volumen.leer(nodo)   Volumen.poner(nodo, 0.2)   Volumen.mover(0.05)
Singleton {
    id: volumen

    readonly property int maximo: Preferencias.leer("volumenes.maximo", 60)     // en % de PipeWire
    readonly property real piso: -34
    readonly property real techo: 60 * Math.log10(maximo / 100)
    property var otras: []                  // las que suenan a la vez (las pone el modulo audio): las teclas las mueven igual
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property real crudo: salida?.ready && salida.audio ? salida.audio.volume : 0

    // parte (0 a 1) <-> dB, con `t` dB en el 100 %
    function dB(p, t) { return piso + (t - piso) * Math.min(1, p); }
    function parte(d, t) { return Math.max(0, Math.min(1, (d - piso) / (t - piso))); }

    function tope(n) { return n.isStream ? 0 : techo; }
    function leer(n) {
        const v = n?.audio?.volume ?? 0;
        return v <= 0 || !n.isSink ? v : parte(60 * Math.log10(v), tope(n));
    }
    function poner(n, p) { if (n?.audio) n.audio.volume = p <= 0 ? 0 : n.isSink ? Math.pow(10, dB(p, tope(n)) / 60) : p; }
    // Las teclas y la rueda. Subir tambien quita el silencio.
    function mover(d) {
        if (!salida?.ready || !salida.audio) return;
        for (const n of [salida, ...otras]) if (n.ready) poner(n, Math.round((leer(n) + d) * 100) / 100);
        if (d > 0 && salida.audio.muted) salida.audio.muted = false;
    }
    // Para pw-cat y pw-play, que piden la amplitud.
    function amplitud(p) { return p <= 0 ? 0 : Math.pow(10, dB(p, 0) / 20); }
    function deAmplitud(a) { return a <= 0 ? 0 : parte(20 * Math.log10(a), 0); }

    function cuidar() { for (const n of [salida, ...otras]) if (n?.ready && n.audio && n.audio.volume > maximo / 100 + 0.003) poner(n, 1); }
    onCrudoChanged: Qt.callLater(cuidar)     // al momento se repetiria a si mismo
    onMaximoChanged: Qt.callLater(cuidar)
    PwObjectTracker { objects: volumen.salida ? [volumen.salida] : [] }
}
