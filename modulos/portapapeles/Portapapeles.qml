import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo
import "clases.js" as Clases

// Historial del portapapeles: cada cosa que se copia (texto o imagen) queda guardada; elegirla la
// vuelve a copiar para pegarla donde sea. Lo que un gestor de contrasenas marca como secreto no se
// guarda (wl-paste lo avisa con CLIPBOARD_STATE=sensitive).
//   qs -c escritorio ipc call portapapeles alternar      (Super+Alt+V)
// Aqui viven los datos; lo que se ve es Escena.
Lanzador {
    id: lanzador
    nombre: "portapapeles"
    tarda: Movimiento.ms(520)          // destruirlo detiene la UI un momento: despues de que la barra acabo de subir

    readonly property string carpeta: Quickshell.statePath("portapapeles")
    readonly property string aqui: Quickshell.shellPath("modulos/portapapeles")
    property var cosas: []              // ver leer.py
    property var fijas: []              // claves que no se borran solas
    property int maximo: 150

    AjustesPortapapeles { datos: lanzador }
    // Para la canasta de la barra, que ensena lo ultimo copiado.
    Component.onCompleted: Paneles.portapapeles = lanzador
    Component.onDestruction: if (Paneles.portapapeles === lanzador) Paneles.portapapeles = null
    function resumen(cosa) { return { icono: Clases.de(cosa).icono, texto: Clases.titulo(cosa), detalle: Clases.de(cosa).nombre + " · " + Clases.hace(cosa.cuando, Date.now()) }; }

    // Aplica los limites de los ajustes (dias, cuantos...) sin esperar a la siguiente copia.
    function purgar() { purga.running = true; }
    Process {
        id: purga
        running: true
        command: [lanzador.aqui + "/guardar.sh", lanzador.carpeta, "purgar"]
        onExited: lanzador.leer()
    }
    onAbiertoChanged: if (abierto) purgar()

    // ---- vigilar lo que se copia
    Process {
        id: vigia
        running: true
        // setpriv: que muera con la UI; si no, al reiniciarla quedaba otro vigia y todo se guardaba dos veces.
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--watch", lanzador.aqui + "/guardar.sh", lanzador.carpeta, String(lanzador.maximo)]
        stdout: SplitParser { onRead: lanzador.leer() }
        // Si se cae (p. ej. al reiniciar el compositor), vuelve a vigilar.
        onExited: reintento.start()
    }
    Timer { id: reintento; interval: 2000; onTriggered: vigia.running = true }

    function leer() { if (!lector.running) lector.running = true; else otraVez = true; }
    property bool otraVez: false
    Process {
        id: lector
        running: true
        command: ["python3", "-I", lanzador.aqui + "/leer.py", lanzador.carpeta]
        stdout: StdioCollector {
            onStreamFinished: {
                try { lanzador.cosas = JSON.parse(text); } catch (e) {}
                if (lanzador.otraVez) { lanzador.otraVez = false; lector.running = true; }
            }
        }
    }
    FileView {
        id: archivo
        path: Quickshell.statePath("portapapeles.json")     // guardar.sh la lee para no borrar las fijadas
        blockLoading: true
        printErrors: false
        onLoaded: { try { lanzador.fijas = JSON.parse(text()).fijas ?? []; } catch (e) {} }
    }

    // ---- acciones
    function copiar(cosa) {
        Quickshell.execDetached(cosa.tipo === "imagen"
            ? ["sh", "-c", 'wl-copy -t "$(file -b --mime-type "$1")" < "$1"', "sh", cosa.archivo]
            : ["sh", "-c", 'wl-copy < "$1"', "sh", cosa.archivo]);
        cerrar();
    }
    // Lo que se lleva al arrastrarla (a la canasta: el portapapeles tapa lo demas). El texto de la lista puede venir cortado.
    function paraLlevar(cosa) {
        if (cosa.tipo === "imagen") return {
            "text/uri-list": "file://" + cosa.archivo.split("/").map(encodeURIComponent).join("/") + "\r\n",
            "application/x-escritorio-nombre": "imagen " + Qt.formatDateTime(new Date(cosa.cuando), "yyyy-MM-dd hh.mm.ss") + "." + cosa.ext
        };
        if (cosa.bytes === cosa.texto.length) return { "text/plain": cosa.texto };
        entero.path = cosa.archivo;
        return { "text/plain": entero.text() };
    }
    FileView { id: entero; blockAllReads: true; printErrors: false }
    function abrirEnlace(cosa) { Paneles.lanzar(["xdg-open", cosa.texto.trim()]); cerrar(); }
    function ponerFijas(lista) { fijas = lista; archivo.setText(JSON.stringify({ fijas: lista }) + "\n"); }
    function fijar(cosa) { ponerFijas(fijas.includes(cosa.clave) ? fijas.filter(k => k !== cosa.clave) : [...fijas, cosa.clave]); }
    function borrar(cosa) {
        cosas = cosas.filter(c => c.clave !== cosa.clave);
        if (fijas.includes(cosa.clave)) fijar(cosa);
        Quickshell.execDetached(["rm", "-f", cosa.archivo]);
    }
    // Todo menos lo fijado.
    function limpiar() {
        const van = cosas.filter(c => !fijas.includes(c.clave));
        if (van.length === 0) return;
        cosas = cosas.filter(c => fijas.includes(c.clave));
        Quickshell.execDetached(["rm", "-f", ...van.map(c => c.archivo)]);
    }

    // Solo para pruebas: lo mismo que el teclado, desde fuera.
    property var escena: null
    Mando {
        target: "portapapeles-prueba"
        function escribir(t: string): void { lanzador.escena?.escribir(t); }
        function mover(n: int): void { lanzador.escena?.mover(n); }
        function estado(): string { const e = lanzador.escena; return e ? JSON.stringify({ n: e.lista.length, clase: e.clase, elegida: e.cosa?.clase ?? "", lugar: e.indice, fijas: lanzador.fijas.length, bajo: Paneles.bajoBarra }) : "cerrado " + Paneles.bajoBarra; }
    }

    panel: Component { Escena { datos: lanzador; Component.onCompleted: lanzador.escena = this; Component.onDestruction: if (lanzador.escena === this) lanzador.escena = null } }
}
