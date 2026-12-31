import QtQuick
import Quickshell
import Quickshell.Io

// Lo que pasa en el equipo mientras `activo` (procesos.py, cada 2 s) y las barras de los ultimos 10 minutos,
// que mide historial.py aunque el menu este cerrado (lo lanza Datos).
Scope {
    id: monitor

    property bool activo: false
    property var dato: null         // { cpu, temp, ram, ramTotal, gpu, baja, sube, apps, procesos }
    property var barras: ({ largo: 20, cpu: [], ram: [], gpu: [], baja: [], sube: [], lee: [], escribe: [] })
    FileView { id: archivo; path: monitor.activo ? Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-historial.json" : ""; blockLoading: true; printErrors: false; onLoaded: { try { monitor.barras = Object.assign({}, monitor.barras, JSON.parse(text())); } catch (e) {} } }
    Timer { running: monitor.activo; repeat: true; interval: 5000; onTriggered: archivo.reload() }
    // "hace 3 min", de la barra i.
    function cuando(i) {
        const s = (barras.cpu.length - 1 - i) * barras.largo;
        return s < barras.largo ? "ahora" : s < 60 ? "hace " + s + " s" : "hace " + Math.floor(s / 60) + " min" + (s % 60 ? " " + s % 60 + " s" : "");
    }

    function terminar(p, forzar) {
        // Con las buenas basta avisarle a la principal: ella cierra a las suyas.
        Quickshell.execDetached(["python3", guion, forzar ? "kill" : "term", ...(forzar ? p.todos : p.raices)]);
    }
    readonly property string guion: Quickshell.shellPath("modulos/aplicaciones/procesos.py")

    Process {
        id: proceso
        running: monitor.activo
        command: ["python3", monitor.guion]
        stdout: SplitParser {
            onRead: linea => {
                let d;
                try { d = JSON.parse(linea); } catch (e) { return; }
                monitor.dato = d;
            }
        }
        stderr: SplitParser { onRead: linea => console.warn("procesos: " + linea) }
    }
}
