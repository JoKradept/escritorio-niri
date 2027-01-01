pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// El volumen de una salida (audifonos, bocinas). PipeWire usa p^3: a 20 % ya son -42 dB y no se oye nada. Aqui es p^2
// (-28 dB). El de las aplicaciones y los microfonos va tal cual.
//   Volumen.leer(nodo)   Volumen.poner(nodo, 0.2)
// El tope cuida los oidos: si algo (las teclas, otro programa) deja la salida en uso mas arriba, la regresa.
Singleton {
    id: volumen

    readonly property real tope: Preferencias.leer("volumenes.tope", 46) / 100      // 46 % = el 60 % de PipeWire
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property real ahora: salida?.ready && salida.audio ? leer(salida) : 0

    function esSalida(n) { return !!n && n.isSink && !n.isStream; }
    function leer(n) { const v = n?.audio?.volume ?? 0; return esSalida(n) ? Math.pow(v, 1.5) : v; }
    function poner(n, p) { if (n?.audio) n.audio.volume = esSalida(n) ? Math.pow(Math.max(0, Math.min(tope, p)), 2 / 3) : p; }
    function cuidar() { if (ahora > tope + 0.004) poner(salida, tope); }

    onAhoraChanged: Qt.callLater(cuidar)     // al momento se repetiria a si mismo
    onTopeChanged: Qt.callLater(cuidar)
    PwObjectTracker { objects: volumen.salida ? [volumen.salida] : [] }
}
