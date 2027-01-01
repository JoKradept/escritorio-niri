import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import qs.nucleo

// Modulo "permisos": lo que el sistema pregunta, con el estilo de la UI.
//   - contrasena de administrador: es el agente de polkit
//   - contrasenas de rbw y del llavero: las trae claves.py
//   - que pantalla o ventana compartir: lo trae portal.py
// (portal.py tambien abre yazi para elegir archivos.)
// Los .py los arranca D-Bus y hablan por un socket: una linea JSON de ida y una de vuelta. Si
// cierran la conexion, la pregunta se quita. Nunca se escribe una contrasena en el registro.
Scope {
    id: modulo

    // ---- peticiones de los .py, una a la vez
    property var cola: []                   // [{ con, datos }]
    function llega(con, linea) {
        let datos;
        try { datos = JSON.parse(linea); } catch (e) { con.connected = false; return; }
        cola = cola.concat([{ con: con, datos: datos }]);
    }
    function seFue(con) { if (cola.some(p => p.con === con)) cola = cola.filter(p => p.con !== con); }
    function responder(r) {
        const p = cola[0];
        if (!p) return;
        p.con.write(JSON.stringify(r) + "\n");
        p.con.flush();
        cola = cola.slice(1);
    }
    SocketServer {
        active: true
        // Con el nombre de la sesion grafica: asi una UI de prueba anidada no le quita las preguntas a la real.
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-permisos-" + Quickshell.env("WAYLAND_DISPLAY") + ".sock"
        handler: Socket {
            id: con
            parser: SplitParser { onRead: linea => modulo.llega(con, linea) }
            onConnectedChanged: if (!connected) modulo.seFue(con)
        }
    }

    // ---- administrador
    PolkitAgent { id: agente }
    readonly property var flujo: agente.isActive ? agente.flow : null

    // Lo que se muestra. Se queda con lo ultimo mientras la ventana se va.
    readonly property var pregunta: flujo ? ({ tipo: "admin" }) : cola.length ? cola[0].datos : null
    property var vista: null
    property var pantalla: null
    property bool saliendo: false
    onPreguntaChanged: {
        if (pregunta) {
            despedida.stop();
            saliendo = false;
            vista = pregunta;
            if (!pantalla) enfocada.running = true;
        } else if (vista) {
            saliendo = true;
            despedida.restart();
        }
    }
    Timer { id: despedida; interval: Movimiento.ms(500); onTriggered: { modulo.vista = null; modulo.pantalla = null; modulo.saliendo = false; } }
    Process {
        id: enfocada
        command: ["niri", "msg", "--json", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                let n = "";
                try { n = JSON.parse(text).name; } catch (e) {}
                const l = Array.from(Quickshell.screens);
                modulo.pantalla = l.find(p => p.name === n) ?? l[0] ?? null;
            }
        }
    }

    LazyLoader {
        active: modulo.pantalla !== null && modulo.vista !== null && modulo.vista.tipo !== "pantalla"
        component: Clave { dueno: modulo }
    }
    LazyLoader {
        active: modulo.pantalla !== null && modulo.vista !== null && modulo.vista.tipo === "pantalla"
        component: Compartir { dueno: modulo }
    }
}
