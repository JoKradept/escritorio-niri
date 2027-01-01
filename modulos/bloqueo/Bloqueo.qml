import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo

// Modulo "bloqueo", lado de la UI: solo recibe la orden. La pantalla de bloqueo es otro proceso (bloqueo.qml).
Scope {
    id: modulo
    readonly property var entorno: ({ ESCRITORIO_ESTADO: Quickshell.stateDir })
    function orden(...que) { Quickshell.execDetached({ command: [Quickshell.shellPath("modulos/bloqueo/bloquear.sh"), ...que], environment: entorno }); }
    IpcHandler {
        target: "bloqueo"
        function bloquear(): void { modulo.orden(); }
        function inactividad(): void { modulo.orden("inactividad"); }
        function suspender(): void { modulo.orden("suspender"); }
        function hibernar(): void { modulo.orden("hibernar"); }
    }
    AjustesBloqueo { fallo: vigia.fallo }

    // Bloquear tambien cuando la orden de dormir viene de fuera (la tapa): ver vigia.py.
    readonly property bool vigila: Preferencias.leer("bloqueo.alSuspender", false) === true
    onVigilaChanged: vigia.running = vigila
    Process {
        id: vigia
        command: ["python3", Quickshell.shellPath("modulos/bloqueo/vigia.py"), Quickshell.shellPath("modulos/bloqueo/bloquear.sh")]
        environment: modulo.entorno
        stdinEnabled: true
        stderr: SplitParser { onRead: linea => console.warn("vigia: " + linea) }
        property bool fallo: false
        onStarted: vive.restart()
        onExited: { vive.stop(); fallo = modulo.vigila; otraVez.start(); }
    }
    Timer { id: vive; interval: 3000; onTriggered: vigia.fallo = false }
    Timer { id: otraVez; interval: 5000; onTriggered: vigia.running = vigila }
}
