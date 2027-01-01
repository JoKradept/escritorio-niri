pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Las ordenes de los atajos sin pasar por `qs ipc`, que tarda unos 50 ms en arrancar: el guion `atajo` escribe un renglon
// en una tuberia, y aqui se llama al Mando que toca. Los Mandos siguen contestando tambien a `qs ipc`.
//   Canal.llamar("grabar", "alternar")      desde la interfaz, sin ningun programa de por medio
Singleton {
    id: canal

    property bool escucha: false        // solo la interfaz (shell.qml): el bloqueo es otro proceso con las mismas piezas y se quedaria con el canal
    property var mandos: []
    function entra(m) { mandos.push(m); }
    function sale(m) { mandos = mandos.filter(x => x !== m); }
    function llamar(objetivo, funcion, ...que) {
        const m = mandos.find(m => m.target === objetivo && m.enabled);
        if (typeof m?.[funcion] === "function") m[funcion](...que);
        else console.warn("sin mando para", objetivo, funcion);
    }
    // El pid es el de quien lee: si muere con la interfaz, `atajo` lo nota.
    Process {
        running: canal.escucha
        command: ["setpriv", "--pdeathsig", "TERM", "sh", "-c", 'rm -f "$1"; mkfifo -m 600 "$1" && echo $$ > "$1.pid" && exec cat <>"$1"', "sh", Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-canal"]
        stdout: SplitParser { onRead: linea => canal.llamar(...linea.trim().split(" ")) }
    }
}
