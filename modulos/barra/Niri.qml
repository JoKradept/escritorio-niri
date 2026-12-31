import QtQuick
import Quickshell
import Quickshell.Io

// Espacios de trabajo y ventanas de niri, al dia con su EventStream.
// Solo lo usa la barra: guarda listas simples y las reemplaza completas para que QML se entere.
Scope {
    id: niri

    property var espacios: []   // {id, idx, name, output, is_active, is_focused, active_window_id}
    property var ventanas: []   // {id, title, app_id, workspace_id, is_focused, layout}
    property var casts: []      // pantallas o ventanas que se estan compartiendo o grabando
    readonly property bool compartiendo: casts.length > 0
    readonly property bool conectado: sock.connected

    function espaciosDe(salida) {
        return espacios.filter(e => e.output === salida).sort((a, b) => a.idx - b.idx);
    }
    function activoDe(salida) {
        return espacios.find(e => e.output === salida && e.is_active) ?? null;
    }
    // En el orden en que se ven: columna y luego fila dentro de la columna.
    function ventanasDe(espacio) {
        const pos = v => v.layout?.pos_in_scrolling_layout ?? [9999, 0];
        return ventanas.filter(v => v.workspace_id === espacio)
                       .sort((a, b) => pos(a)[0] - pos(b)[0] || pos(a)[1] - pos(b)[1] || a.id - b.id);
    }

    function accion(...args) { Quickshell.execDetached(["niri", "msg", "action", ...args]); }
    function enfocarVentana(id) { accion("focus-window", "--id", String(id)); }
    function cerrarVentana(id) { accion("close-window", "--id", String(id)); }
    function enfocarEspacio(e) {
        // focus-workspace usa el indice de la pantalla enfocada: primero se va a la suya.
        Quickshell.execDetached(["sh", "-c", 'niri msg action focus-monitor "$1" && niri msg action focus-workspace "$2"', "sh", e.output, String(e.idx)]);
    }

    function clave(c) { return c.stream_id ?? c.id ?? c.session_id; }
    function recibir(linea) {
        let m;
        try { m = JSON.parse(linea); } catch (e) { return; }
        if (m.WorkspacesChanged) {
            espacios = m.WorkspacesChanged.workspaces;
        } else if (m.WorkspaceActivated) {
            const a = m.WorkspaceActivated, salida = espacios.find(e => e.id === a.id)?.output;
            espacios = espacios.map(e => Object.assign({}, e, {
                is_active: e.output === salida ? e.id === a.id : e.is_active,
                is_focused: a.focused ? e.id === a.id : e.is_focused
            }));
        } else if (m.WorkspaceActiveWindowChanged) {
            const a = m.WorkspaceActiveWindowChanged;
            espacios = espacios.map(e => e.id === a.workspace_id ? Object.assign({}, e, { active_window_id: a.active_window_id }) : e);
        } else if (m.WindowsChanged) {
            ventanas = m.WindowsChanged.windows;
        } else if (m.WindowOpenedOrChanged) {
            const v = m.WindowOpenedOrChanged.window;
            const resto = ventanas.filter(x => x.id !== v.id).map(x => v.is_focused ? Object.assign({}, x, { is_focused: false }) : x);
            ventanas = [...resto, v];
        } else if (m.WindowClosed) {
            ventanas = ventanas.filter(x => x.id !== m.WindowClosed.id);
        } else if (m.WindowFocusChanged) {
            const id = m.WindowFocusChanged.id;
            ventanas = ventanas.map(x => (x.is_focused !== (x.id === id)) ? Object.assign({}, x, { is_focused: x.id === id }) : x);
        } else if (m.CastsChanged) {
            casts = m.CastsChanged.casts ?? [];
        } else if (m.CastStartedOrChanged) {
            const c = m.CastStartedOrChanged.cast ?? m.CastStartedOrChanged;
            casts = [...casts.filter(x => clave(x) !== clave(c)), c];
        } else if (m.CastStopped) {
            const id = clave(m.CastStopped);
            casts = casts.filter(x => clave(x) !== id);
        } else if (m.WindowLayoutsChanged) {
            const cambios = new Map(m.WindowLayoutsChanged.changes);
            ventanas = ventanas.map(x => cambios.has(x.id) ? Object.assign({}, x, { layout: cambios.get(x.id) }) : x);
        }
    }

    Socket {
        id: sock
        path: Quickshell.env("NIRI_SOCKET")
        connected: true
        onConnectedChanged: {
            if (connected) { write('"EventStream"\n'); flush(); }
            else reconectar.start();
        }
        onError: reconectar.start()
        parser: SplitParser { onRead: linea => niri.recibir(linea) }
    }
    Timer {
        id: reconectar
        interval: 2000
        onTriggered: if (!sock.connected) sock.connected = true
    }
}
