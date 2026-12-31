import QtQuick
import qs.nucleo
import "util.js" as Util

// Perilla atada a uno o varios nodos de PipeWire (los flujos de una misma app van juntos).
PerillaPanel {
    id: perilla

    property var nodos: []
    readonly property var nodo: nodos.length ? nodos[0] : null
    listo: nodo !== null && nodo.ready && nodo.audio !== null    // antes de `ready` el volumen dice 0
    readonly property bool entrada: nodo !== null && Util.esEntrada(nodo)

    predeterminado: 1
    valor: listo ? nodo.audio.volume : 0
    apagada: listo ? nodo.audio.muted : false
    icono: Util.iconoVolumen(1, false, entrada)
    iconoApagada: Util.iconoVolumen(1, true, entrada)
    onMovido: v => {
        for (const n of nodos) {
            if (!n.audio) continue;
            n.audio.volume = v;
            if (n.audio.muted && v > 0) n.audio.muted = false;
        }
    }
    onPulsada: {
        const callar = !apagada;
        for (const n of nodos) if (n.audio) n.audio.muted = callar;
    }
}
