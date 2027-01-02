import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.nucleo
import "../../nucleo/flujos.js" as Util

// Que apps usan la camara o el microfono (la capsula verde de la barra) y los avisos cortos del teclado.
Scope {
    id: yo
    readonly property bool quiere: Preferencias.leer("barra.uso", true) !== false
    readonly property bool cortos: Preferencias.leer("notificaciones.cortos", true) !== false
    property var abren: []              // programas con la camara abierta (uso.py)

    // De un aparato de entrada a una app; lo que oye a las bocinas (el visualizador) sale de una salida y no cuenta.
    // Se mira el audio de la app y no el del aparato: a un microfono virtual (filtro de ruido) Quickshell no se lo ve.
    readonly property var oyen: !quiere ? [] : Pipewire.linkGroups.values.filter(e => e.source && !e.source.isStream && !e.source.isSink && e.target?.isStream && e.target.audio).map(e => e.target)
    onOyenChanged: firme.restart()
    property var seguidos: []
    // Su nombre solo llega al vincularlo, y vincular uno que ya se fue reinicia la conexion (ver nucleo/Flujos.qml): se espera a que dure.
    Timer { id: firme; interval: 600; onTriggered: yo.seguidos = yo.oyen }
    PwObjectTracker { objects: yo.seguidos }
    readonly property var conMicro: unicos(seguidos.filter(n => n).map(deFlujo))
    function deFlujo(n) { const t = Util.nombre(n); return t === "WEBRTC VoiceEngine" ? n.properties["application.process.binary"] || t : t; }       // Discord y otras
    // Por PipeWire la camara la abre el, y la app es quien esta conectada.
    readonly property var conCamara: unicos(abren.reduce((l, n) => l.concat(n === "pipewire" ? porPipewire : [deComando(n)]), []))
    readonly property var porPipewire: {
        const l = Pipewire.linkGroups.values.filter(e => e.source && !e.source.audio && /^(v4l2|libcamera)/.test(e.source.name) && e.target).map(e => Util.nombre(e.target));
        return l.length > 0 ? l : ["Una app"];
    }
    readonly property var apps: unicos(conCamara.concat(conMicro)).map(n => ({ n: n, camara: conCamara.includes(n), micro: conMicro.includes(n) }))

    // «Firefox» y «firefox» son la misma.
    function unicos(l) { const v = {}; for (const n of l) if (n && !v[n.toLowerCase()]) v[n.toLowerCase()] = n; return Object.values(v); }
    function deComando(n) { return DesktopEntries.heuristicLookup(n)?.name || n.charAt(0).toUpperCase() + n.slice(1); }
    function dice(a) { return a.camara && a.micro ? "Usa la cámara y el micrófono" : a.camara ? "Usa la cámara" : "Usa el micrófono"; }

    property var antes: null
    function llego(linea) {
        let d;
        try { d = JSON.parse(linea); } catch (e) { return; }
        abren = d.camara;
        if (antes && d.mayus !== antes.mayus) Paneles.corto(d.mayus ? "󰪛" : "󰬶", d.mayus ? "Mayúsculas prendidas" : "Mayúsculas apagadas");
        if (antes && d.num !== antes.num) Paneles.corto("󰎠", d.num ? "Números prendidos" : "Números apagados");
        antes = d;
    }
    readonly property var pide: (cortos ? ["teclas"] : []).concat(quiere ? ["camara"] : [])
    onPideChanged: { vigila.running = false; otra.restart(); }
    Component.onCompleted: otra.restart()
    Timer { id: otra; interval: 200; onTriggered: { yo.antes = null; yo.abren = []; vigila.running = yo.pide.length > 0; } }
    Process {
        id: vigila
        command: ["setpriv", "--pdeathsig", "TERM", "python3", Quickshell.shellPath("modulos/barra/uso.py"), ...yo.pide]
        stdout: SplitParser { onRead: linea => yo.llego(linea) }
    }
}
