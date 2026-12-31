import QtQuick
import Quickshell
import Quickshell.Io

// Historial de uso, una muestra cada 2 s (los ultimos 40: poco mas de un minuto).
// CPU y memoria se leen de /proc; la GPU, de nvidia-smi, que se deja corriendo y manda una linea por muestra.
Scope {
    id: rec

    property bool activo: true       // sin nadie mirando las graficas no mide nada
    readonly property int cuantos: 40
    property var cpu: []
    property var gpu: []
    property var ram: []
    property var swap: []            // swap en disco (archivo o particion); la zram no cuenta: vive en la RAM
    property real ramTotal: 0        // GiB
    property real swapTotal: 0
    property real ramUsada: 0
    property real swapUsada: 0

    function meter(lista, v) { return [...lista, v].slice(-cuantos); }

    property var antes: null         // [ocupado, total] de /proc/stat
    FileView { id: stat; path: "/proc/stat"; blockLoading: true }
    FileView { id: memoria; path: "/proc/meminfo"; blockLoading: true }
    FileView { id: swaps; path: "/proc/swaps"; blockLoading: true }

    Timer {
        running: rec.activo
        repeat: true
        triggeredOnStart: true
        interval: 2000
        onTriggered: {
            stat.reload();
            const c = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const ocioso = c[3] + c[4], total = c.reduce((a, b) => a + b, 0);
            if (rec.antes) {
                const dt = total - rec.antes[1];
                rec.cpu = rec.meter(rec.cpu, dt > 0 ? 1 - (ocioso - rec.antes[0]) / dt : 0);
            }
            rec.antes = [ocioso, total];

            memoria.reload();
            const m = {};
            for (const l of memoria.text().split("\n")) {
                const p = l.split(/:\s+/);
                if (p.length === 2) m[p[0]] = parseInt(p[1]) / 1048576;   // kB -> GiB
            }
            rec.ramTotal = m.MemTotal ?? 0;
            rec.ramUsada = (m.MemTotal ?? 0) - (m.MemAvailable ?? 0);
            // /proc/swaps: nombre, tipo, tamano y usado en kB. Se saltan las /dev/zram*.
            swaps.reload();
            let tam = 0, usado = 0;
            for (const l of swaps.text().split("\n").slice(1)) {
                const c = l.trim().split(/\s+/);
                if (c.length >= 4 && !c[0].startsWith("/dev/zram")) { tam += +c[2]; usado += +c[3]; }
            }
            rec.swapTotal = tam / 1048576;
            rec.swapUsada = usado / 1048576;
            rec.ram = rec.meter(rec.ram, rec.ramTotal > 0 ? rec.ramUsada / rec.ramTotal : 0);
            rec.swap = rec.meter(rec.swap, rec.swapTotal > 0 ? rec.swapUsada / rec.swapTotal : 0);
        }
    }

    Process {
        id: nvidia
        running: rec.activo
        command: ["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits", "-lms", "2000"]
        stdout: SplitParser {
            onRead: linea => {
                const v = parseFloat(linea);
                if (!isNaN(v)) rec.gpu = rec.meter(rec.gpu, v / 100);
            }
        }
        onExited: if (rec.activo) reintento.start()     // sin NVIDIA (modo hibrido apagado, etc.) solo no hay linea
    }
    Timer { id: reintento; interval: 30000; onTriggered: nvidia.running = Qt.binding(() => rec.activo) }
}
