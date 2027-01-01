pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Lo que los ajustes cambian de niri. Cada parte ("aspecto", "ventanas", "entrada") es un texto KDL que se guarda en su
// propio archivo si niri lo acepta (ver niri.py). La parte la arma su modulo con lo que hay en Preferencias.
//   NiriAjustes.releer()                               al abrir los ajustes
//   NiriAjustes.base("layout.gaps", 16)                lo que dice tu config.kdl (sin nuestras partes); 16 si no lo dice
//   NiriAjustes.escribir("ventanas", "layout { gaps 20; }")
Singleton {
    id: niri

    property var valores: ({})
    property var atajos: []                 // [{ teclas, titulo, accion, args }]
    property bool leido: false
    property bool enlazado: true            // config.kdl incluye nuestras partes; si no, los cambios no se notan
    property string error: ""               // por que no se guardo lo ultimo

    function base(clave, fabrica) { const v = valores[clave]; return v === undefined ? fabrica : v[0]; }
    function tiene(clave) { return valores[clave] !== undefined; }
    function releer() { lector.running = true; }

    property var pendientes: ({})
    function escribir(parte, texto) {
        pendientes = Object.assign({}, pendientes, { [parte]: texto });
        junta.restart();
    }
    Timer { id: junta; interval: 250; onTriggered: niri.seguir() }      // al arrastrar una barra, solo lo ultimo
    function seguir() {
        const parte = Object.keys(pendientes)[0];
        if (escritor.running || parte === undefined) return;
        const p = Object.assign({}, pendientes);
        escritor.texto = p[parte];
        delete p[parte];
        pendientes = p;
        escritor.command = ["python3", programa, "escribir", parte];
        escritor.stdinEnabled = true;
        escritor.running = true;
    }
    property string errorAtajo: ""
    function cambiarAtajo(vieja, nueva) { if (!mudanza.running) { errorAtajo = ""; mudanza.exec(["python3", programa, "atajo", vieja, nueva]); } }
    function enlazar() { enlace.running = true; }

    readonly property string programa: Quickshell.shellPath("nucleo/niri.py")
    Process {
        id: lector
        command: ["python3", niri.programa, "leer"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    niri.valores = d.valores; niri.atajos = d.atajos; niri.enlazado = d.enlazado; niri.leido = true;
                } catch (e) {}
            }
        }
    }
    Process {
        id: escritor
        property string texto: ""
        onStarted: { write(texto); stdinEnabled = false; }
        stderr: StdioCollector { id: queja }
        onExited: codigo => { niri.error = codigo === 0 ? "" : queja.text.trim(); niri.seguir(); }
    }
    Process {
        id: mudanza
        stderr: StdioCollector { id: quejaAtajo }
        onExited: codigo => { niri.errorAtajo = codigo === 0 ? "" : quejaAtajo.text.trim(); niri.releer(); }
    }
    Process {
        id: enlace
        command: ["python3", niri.programa, "enlazar"]
        stderr: StdioCollector { id: quejaEnlace }
        onExited: codigo => { niri.error = codigo === 0 ? "" : quejaEnlace.text.trim(); niri.releer(); }
    }
}
