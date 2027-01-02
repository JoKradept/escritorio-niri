import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo
import "hora.js" as H

// El panel de la hora y lo que sigue vivo con el cerrado: el temporizador y las alarmas. La barra lo usa por Paneles.hora.
Lanzador {
    id: yo
    nombre: "hora"
    tarda: Movimiento.ms(500)

    property string pestana: "hoy"          // "hoy" | "tiempo"
    readonly property bool enBarra: Preferencias.leer("hora.enBarra", true) === true
    readonly property bool doce: Preferencias.leer("barra.doceHoras", true) === true
    readonly property bool lunes: Preferencias.leer("hora.lunes", true) === true
    // Un clic en la barra: abre en esa pestana, cambia a ella, o cierra si ya es la que se ve.
    function ir(p) { if (abierto && pestana === p) cerrar(); else { pestana = p; abrir(); } }
    function copiar() { const d = new Date(); Quickshell.execDetached(["wl-copy", "--", H.largo(d.getTime(), true) + ", " + H.hora(d.getHours(), d.getMinutes(), doce)]); }

    Component.onCompleted: Paneles.hora = yo
    Component.onDestruction: if (Paneles.hora === yo) Paneles.hora = null

    Clima { id: cielo }
    AjustesHora { clima: cielo }

    // ---- lo que se recuerda
    property var alarmas: []                // [{ h, m, dias, on, toca (ms), pospuesta }]
    property int total: 300                 // s, lo que se pidio
    property double fin: 0                  // ms en que termina; 0: no corre
    property int queda: 0                   // s, en pausa
    FileView {
        id: archivo
        path: Quickshell.statePath("hora.json")
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (Array.isArray(d.alarmas)) yo.alarmas = d.alarmas.filter(a => Number.isInteger(a.h) && Number.isInteger(a.m) && Array.isArray(a.dias));
                if (d.total > 0) yo.total = d.total;
                yo.fin = Number(d.fin) || 0;
                yo.queda = Number(d.queda) || 0;
            } catch (e) {}
            Qt.callLater(yo.revisar);        // puede leerse despues de onCompleted
        }
    }
    function guardar() { archivo.setText(JSON.stringify({ alarmas: alarmas, total: total, fin: fin, queda: queda }) + "\n"); }

    // ---- temporizador
    property double ahora: Date.now()
    readonly property bool corre: fin > 0
    readonly property int resta: corre ? Math.max(0, Math.ceil((fin - ahora) / 1000)) : queda
    readonly property string letrero: H.resta(resta)
    Timer { running: yo.corre; interval: 250; repeat: true; onTriggered: { const d = Date.now(); if (Math.ceil((yo.fin - d) / 1000) !== yo.resta) yo.ahora = d; if (d >= yo.fin) yo.termino(); } }
    function empezar(s) { total = s; queda = 0; ahora = Date.now(); fin = ahora + s * 1000; guardar(); }
    function pausar() {
        if (corre) { queda = resta; fin = 0; }
        else { ahora = Date.now(); fin = ahora + (queda || total) * 1000; queda = 0; }
        guardar();
    }
    function sumar(s) { if (corre) fin += s * 1000; else queda = resta + s; total = Math.max(total, resta); guardar(); }
    function quitar() { fin = 0; queda = 0; guardar(); }
    function termino() {
        const tarde = Date.now() - fin;
        fin = 0; queda = 0; guardar();
        if (tarde < H.TARDE) timbrar("Terminó el temporizador", "Eran " + H.duracion(total) + ".", () => yo.empezar(300));
    }

    // ---- alarmas
    function poner(lista) { alarmas = lista.slice().sort((a, b) => a.h * 60 + a.m - b.h * 60 - b.m); guardar(); }
    function agregar(h, m, dias) { poner(alarmas.concat([{ h: h, m: m, dias: dias, on: true, toca: H.proxima(h, m, dias, Date.now()) }])); revisar(); }
    function prender(a, si) { poner(alarmas.map(x => x !== a ? x : Object.assign({}, a, { on: si, toca: H.proxima(a.h, a.m, a.dias, Date.now()) }))); revisar(); }
    function borrar(a) { poner(alarmas.filter(x => x !== a)); }
    function posponer() {
        const t = Date.now() + 300000, d = new Date(t);
        poner(alarmas.concat([{ h: d.getHours(), m: d.getMinutes(), dias: [], on: true, toca: t, pospuesta: true }]));
        revisar();
    }
    // Cada minuto a lo mas: asi la agarra tambien al despertar la laptop o si cambia la hora.
    readonly property double siguiente: alarmas.reduce((n, a) => a.on && (n === 0 || a.toca < n) ? a.toca : n, 0)
    Timer { id: espera; onTriggered: yo.revisar() }
    function revisar() {
        const r = H.revisar(alarmas, Date.now());
        if (r.suenan.length + r.perdidas.length > 0) poner(r.quedan);
        for (const a of r.suenan) timbrar("Alarma", H.hora(a.h, a.m, doce), () => yo.posponer());
        for (const a of r.perdidas) Quickshell.execDetached(["notify-send", "-a", "Alarma", "Se pasó una alarma", "Era " + H.hora(a.h, a.m, doce) + " y la laptop estaba suspendida o apagada."]);
        if (siguiente > 0) { espera.interval = Math.max(50, Math.min(60000, siguiente - Date.now() + 20)); espera.restart(); } else espera.stop();
    }

    // ---- sonar: un aviso urgente (se queda hasta que se cierra) y el timbre mientras siga ahi
    property int sonando: 0
    function timbrar(titulo, cuerpo, mas) { timbre.createObject(yo, { titulo: titulo, cuerpo: cuerpo, mas: mas }); }
    Component {
        id: timbre
        Process {
            id: suyo
            property string titulo
            property string cuerpo
            property var mas
            running: true
            command: ["setpriv", "--pdeathsig", "TERM", "notify-send", "-u", "critical", "-a", titulo === "Alarma" ? "Alarma" : "Temporizador", "-A", "listo=Listo", "-A", "mas=5 min más", titulo, cuerpo]
            stdout: StdioCollector { id: eligio }
            Component.onCompleted: yo.sonando++
            onExited: { yo.sonando--; if (eligio.text.trim() === "mas") mas(); destroy(); }
        }
    }
    Timer { property int veces: 0; running: yo.sonando > 0 && veces < 60; interval: 2000; repeat: true; triggeredOnStart: true; onTriggered: { veces++; Sonidos.toca("alarma"); } readonly property int cuantos: yo.sonando; onCuantosChanged: veces = 0 }

    panel: Component { PanelHora { datos: yo; clima: cielo } }
}
