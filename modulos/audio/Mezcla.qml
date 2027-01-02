import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.nucleo
import "eq.js" as Eq

// El ecualizador y las salidas que suenan a la vez que la principal. Ninguno toca la salida predeterminada ni su volumen.
Scope {
    id: yo
    readonly property var aparatos: Pipewire.nodes.values.filter(n => n.audio !== null && n.isSink && !n.isStream && !/^escritorio-/.test(n.name))
    readonly property var principal: Pipewire.defaultAudioSink

    // ---- ecualizador: un filtro de PipeWire en su propio proceso (ver eq.js)
    readonly property bool ecualiza: Preferencias.leer("audio.ecualizador", false) === true
    readonly property var curva: Eq.limpia(Preferencias.leer("audio.curva", Eq.CURVAS.graves))
    readonly property string nombreCurva: Object.keys(Eq.CURVAS).find(k => Eq.CURVAS[k].join() === curva.join()) ?? "propia"
    readonly property real bajado: -Eq.pico(curva)          // dB
    readonly property var filtro: Pipewire.nodes.values.find(n => n.name === "escritorio-eq") ?? null
    function ponerCurva(l) { const c = Eq.limpia(l); Preferencias.poner("audio.curva", c.join() === Eq.CURVAS.graves.join() ? undefined : c); }
    onCurvaChanged: if (filtro) junta.restart()
    onEcualizaChanged: eq.running = ecualiza
    Component.onCompleted: eq.running = ecualiza
    Process {
        id: eq
        command: ["setpriv", "--pdeathsig", "TERM", "sh", "-c", "printf %s \"$1\" > \"$2\" && exec pipewire -c \"$2\"", "sh", Eq.conf(yo.curva), Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-eq.conf"]
        onExited: if (yo.ecualiza) otraVez.restart()        // se reinicio PipeWire
    }
    Timer { id: otraVez; interval: 3000; onTriggered: if (yo.ecualiza) eq.running = true }
    // Al mover una banda llegan muchos cambios: uno cada 60 ms, y el ultimo siempre.
    Timer { id: junta; interval: 60; onTriggered: { if (ajusta.running) { restart(); return; } if (yo.filtro) { ajusta.command = ["pw-cli", "s", yo.filtro.id, "Props", Eq.valores(yo.curva)]; ajusta.running = true; } } }
    Process { id: ajusta }

    // ---- otras salidas a la vez: cada una copia lo que suena en la principal, con su propio volumen
    readonly property var pedidas: { const l = Preferencias.leer("audio.tambien", []); return Array.isArray(l) ? l : []; }
    readonly property var otras: !principal ? [] : aparatos.filter(n => n !== principal && pedidas.includes(n.name))
    function tambien(n, si) { const l = pedidas.filter(x => x !== n.name).concat(si ? [n.name] : []); Preferencias.poner("audio.tambien", l.length > 0 ? l : undefined); }
    Binding { target: Volumen; property: "otras"; value: yo.otras }
    PwObjectTracker { objects: yo.otras }
    Variants {
        // La principal va en la clave: si cambia, se hace otra copia. Una que siguiera a la predeterminada podria copiarse a si misma.
        model: yo.otras.map(n => yo.principal.name + "\n" + n.name)
        Scope {
            id: copia
            required property string modelData
            readonly property var nombres: modelData.split("\n")
            readonly property var nodo: yo.otras.find(n => n.name === nombres[1]) ?? null
            readonly property bool lista: (nodo?.ready ?? false) && nodo.audio !== null
            readonly property real crudo: lista ? nodo.audio.volume : 0
            readonly property bool callar: yo.principal?.audio?.muted ?? false
            // No suena hasta estar dentro del maximo seguro.
            onListaChanged: if (lista) { nodo.audio.muted = callar; Volumen.cuidar(); Qt.callLater(() => { suya.running = true; }); }
            onCrudoChanged: Qt.callLater(Volumen.cuidar)
            onCallarChanged: if (lista) nodo.audio.muted = callar
            Process {
                id: suya
                command: ["setpriv", "--pdeathsig", "TERM", "pw-loopback", "-C", copia.nombres[0], "-P", copia.nombres[1],
                    "-i", "{ stream.capture.sink = true node.name = escritorio-copia node.passive = true node.dont-fallback = true node.dont-reconnect = true }",
                    "-o", "{ node.name = escritorio-copia-salida node.dont-fallback = true node.dont-reconnect = true state.restore-props = false }"]
            }
        }
    }
}
