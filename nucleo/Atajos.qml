pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Los atajos de teclado que abren cada modulo, leidos de la configuracion de niri: si el usuario los
// cambia, los rotulos de la barra dicen lo correcto. de("ajustes") -> "Super+O", o "" si no tiene.
// shortcut: solo lee config.kdl, seguir sus `include` si alguien guarda ahi sus atajos.
Singleton {
    id: atajos
    property var cuales: ({})
    function de(modulo) { return cuales[modulo] ?? ""; }
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/niri/config.kdl"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const d = {};
            for (const linea of text().split("\n")) {
                const m = linea.match(/^\s*([\w+]+)[^{\/]*\{[^}]*(?:"ipc" "call"|\/atajo") "(\w+)" "alternar"/);
                if (m && !d[m[2]]) d[m[2]] = m[1].replace("Mod", "Super").replace("Space", "Espacio");
            }
            atajos.cuales = d;
        }
    }
}
