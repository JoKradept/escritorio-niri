pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// El volumen de una salida (audifonos, bocinas). PipeWire usa p^3: a 20 % ya son -42 dB, y el control de unos audifonos USB
// acaba en -35: de ahi para abajo no se oye nada. Aqui 1 % son -34 dB, 20 % -24, 46 % -13 y 100 % 0; 0 es silencio.
// El de las aplicaciones y los microfonos va tal cual.
//   Volumen.leer(nodo)   Volumen.poner(nodo, 0.2)
// El tope cuida los oidos: si algo (las teclas, otro programa) deja la salida en uso mas arriba, la regresa.
Singleton {
    id: volumen

    readonly property real tope: Preferencias.leer("volumenes.tope", 46) / 100      // 46 % = el 60 % de PipeWire
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property real ahora: salida?.ready && salida.audio ? leer(salida) : 0

    readonly property real piso: 34         // dB
    readonly property real forma: 1.52      // deja 46 % donde PipeWire tiene 60 %
    function deParte(p) { return p <= 0 ? 0 : p >= 1 ? p : Math.pow(10, -piso * Math.pow(1 - p, forma) / 60); }
    function aParte(v) { return v <= 0 ? 0 : v >= 1 ? v : Math.max(0, 1 - Math.pow(-60 * Math.log10(v) / piso, 1 / forma)); }
    function esSalida(n) { return !!n && n.isSink && !n.isStream; }
    function leer(n) { const v = n?.audio?.volume ?? 0; return esSalida(n) ? aParte(v) : v; }
    function poner(n, p) { if (n?.audio) n.audio.volume = esSalida(n) ? deParte(Math.min(tope, p)) : p; }
    function cuidar() { if (ahora > tope + 0.004) poner(salida, tope); }

    onAhoraChanged: Qt.callLater(cuidar)     // al momento se repetiria a si mismo
    onTopeChanged: Qt.callLater(cuidar)
    PwObjectTracker { objects: volumen.salida ? [volumen.salida] : [] }
}
