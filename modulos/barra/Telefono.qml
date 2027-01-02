import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo

// El telefono, por KDE Connect (telefono.py habla con el). Aqui vive lo que se sabe de el y lo que se le pide.
Scope {
    id: telefono

    property bool hay: false                // KDE Connect esta instalado
    property var aparatos: []               // ver telefono.py
    readonly property var emparejados: aparatos.filter(a => a.emparejado)
    readonly property var actual: emparejados.find(a => a.alcance) ?? emparejados[0] ?? null
    readonly property bool conectado: actual?.alcance ?? false
    property string error: ""
    property string dicho: ""               // lo ultimo que se mando (KDE Connect no avisa si llego)
    property bool abriendo: false           // esperando a que el telefono comparta sus archivos

    function pedir(que, datos, id) {
        error = ""; dicho = "";
        const quien = id ?? actual?.id ?? "";
        puente.write(JSON.stringify(Object.assign({ que: que, id: quien }, datos)) + "\n");
    }
    function llega(linea) {
        let d;
        try { d = JSON.parse(linea); } catch (e) { return; }
        if (d.error !== undefined) { abriendo = false; dicho = ""; error = d.error; return; }
        if (d.abrir !== undefined) { abriendo = false; Paneles.lanzar(["kitty", "--class", "yazi", "-e", "yazi", d.abrir]); return; }
        hay = d.hay;
        aparatos = d.aparatos;
    }
    Process {
        id: puente
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "python3", Quickshell.shellPath("modulos/barra/telefono.py")]
        stdinEnabled: true
        stdout: SplitParser { onRead: linea => telefono.llega(linea) }
        stderr: SplitParser { onRead: linea => console.warn("telefono: " + linea) }
        onExited: otraVez.start()
    }
    Timer { id: otraVez; interval: 5000; onTriggered: puente.running = true }

    // ---- mandarle cosas
    function enviar(urls) {
        if (!conectado || urls.length === 0) return;
        pedir("enviar", { urls: urls });
        dicho = urls.length === 1 ? "Enviando: " + decodeURIComponent(urls[0].replace(/\/+$/, "").split("/").pop()) : "Enviando " + urls.length + " archivos";
    }
    function enviarTexto(t) { if (!conectado || t.trim() === "") return; pedir("texto", { texto: t }); dicho = "Enviando el texto"; }
    function elegirEnvio() { if (conectado && !elige.running) elige.running = true; }
    Process {
        id: elige
        command: ["python3", Quickshell.shellPath("modulos/barra/elegir-envio.py")]
        stdout: StdioCollector { onStreamFinished: telefono.enviar(text.split("\n").filter(u => u !== "")) }
    }

    // ---- sus archivos
    function archivos() { if (!conectado || abriendo) return; pedir("archivos"); abriendo = true; }

    // ---- su pantalla
    readonly property bool viendo: mira.running
    property string falta: ""               // "" | "conectar" | "aceptar": que hacer en el telefono para verla
    property bool emparejando: empareja.running
    function verPantalla() {
        if (viendo) { mira.running = false; return; }
        error = ""; dicho = ""; falta = "";
        mira.command = [guion, "ver", actual?.nombre ?? "Teléfono"];
        mira.running = true;
    }
    readonly property string guion: Quickshell.shellPath("modulos/barra/pantalla-telefono.sh")
    signal pideAyuda                        // no se pudo ver la pantalla: la ventanita dice como
    Process {
        id: mira
        stderr: StdioCollector { id: porque }
        onExited: codigo => {
            telefono.falta = codigo === 3 ? "conectar" : codigo === 4 ? "aceptar" : "";
            if (codigo === 5) telefono.error = porque.text.trim();
            if (codigo === 3) telefono.hacerQr();
            if (codigo === 3 || codigo === 4 || codigo === 5) telefono.pideAyuda();
        }
    }
    // El QR de «Vincular con código QR»: sigue esperando aunque se cierre la ventanita (hay que ir por el telefono).
    property string qr: ""                  // imagen, o "" si no hay
    property bool uniendo: false
    function hacerQr() { if (!lector.running) { error = ""; lector.running = true; } }
    Process {
        id: lector
        command: [telefono.guion, "qr"]
        stdout: SplitParser { onRead: l => { if (l.startsWith("qr ")) telefono.qr = "file://" + l.slice(3) + "?" + Date.now(); else if (l === "uniendo") telefono.uniendo = true; } }
        stderr: StdioCollector { id: sinQr }
        onExited: codigo => {
            telefono.qr = ""; telefono.uniendo = false;
            if (codigo === 0) telefono.verPantalla(); else if (sinQr.text.trim() !== "") telefono.error = sinQr.text.trim();
        }
    }
    function emparejarPantalla(codigo) { lector.running = false; error = ""; empareja.command = [guion, "emparejar", codigo]; empareja.running = true; }
    Process {
        id: empareja
        stderr: StdioCollector { id: malo }
        onExited: codigo => { if (codigo === 0) telefono.verPantalla(); else telefono.error = malo.text.trim() || "No se pudo emparejar"; }
    }
}
