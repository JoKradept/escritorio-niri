import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo

// Actualizaciones pendientes del sistema (pacman y AUR): las busca cada 6 h y las instala el usuario, en una terminal.
Scope {
    id: yo
    readonly property bool quiere: Preferencias.leer("notificaciones.actualizaciones", true) === true
    property var lista: []                  // [{ n: nombre, de, a, aur, nota }]
    property double cuando: 0               // la ultima vez que se busco
    property bool hay: false                // el guion ya creo su carpeta: se puede vigilar
    property bool fallo: false              // sin conexion: se vuelve a intentar en media hora
    readonly property bool buscando: busca.running && busca.que === "revisar"
    readonly property string guion: Quickshell.shellPath("modulos/barra/actualizaciones.sh")
    readonly property string carpeta: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/escritorio/pacman"
    readonly property bool reinicia: lista.some(p => p.nota === "pide reiniciar")

    // El nucleo y lo que ya esta corriendo no cambian hasta reiniciar. Quickshell va compilado para una version de Qt.
    function nota(n) { return /^(linux(-zen|-lts|-hardened)?|nvidia.*|systemd|glibc|(amd|intel)-ucode)$/.test(n) ? "pide reiniciar" : n === "qt6-base" ? "cambia Qt: la interfaz puede pedir recompilar Quickshell" : ""; }
    function revisar() { if (!busca.running) { busca.que = "revisar"; busca.running = true; } }
    function repasar() { if (quiere && !busca.running) { busca.que = "quedan"; busca.running = true; } }       // sin red
    function instalar() { Paneles.lanzar(["kitty", "--title", "Actualizar el sistema", "-e", guion, "instalar"]); }

    Process {
        id: busca
        property string que: "quedan"
        command: [yo.guion, que]
        stdout: StdioCollector { id: salio }
        onExited: codigo => {
            yo.hay = codigo !== 3;
            if (codigo === 3) { yo.lista = []; return; }        // no es Arch
            if (que === "revisar") { yo.fallo = codigo !== 0; if (codigo === 0) { yo.cuando = Date.now(); archivo.setText(yo.cuando + "\n"); } }
            if (codigo !== 0) return;
            const l = salio.text.trim().split("\n").filter(x => x !== "").map(x => x.split(" ")).map(p => ({ n: p[0], de: p[1], a: p[2], aur: p[3] === "aur", nota: yo.nota(p[0]) }));
            yo.lista = l.filter(p => p.nota !== "").concat(l.filter(p => p.nota === ""));
        }
    }
    FileView {
        id: archivo
        path: Quickshell.statePath("actualizaciones")
        blockLoading: true
        printErrors: false
        onLoaded: yo.cuando = Number(text()) || 0
    }
    // Al terminar la terminal.
    FileView { path: yo.hay ? yo.carpeta + "/listo" : ""; watchChanges: true; printErrors: false; onFileChanged: yo.repasar() }
    Component.onCompleted: repasar()
    Timer {
        running: yo.quiere
        repeat: true
        interval: 60000
        property double intento: 0
        onTriggered: {
            const d = Date.now();
            if (d - yo.cuando < 21600000 || d - intento < 1800000) return;
            intento = d;
            yo.revisar();
        }
    }
}
