import QtQuick
import Quickshell
import Quickshell.Io

// Pregunta a niri cual pantalla tiene el foco, por su socket: lanzar `niri msg` tarda unos 10 ms y se nota al abrir.
//   PantallaFoco { id: foco; onHallada: p => ... }      foco.preguntar()
Scope {
    id: foco
    signal hallada(var pantalla)        // la primera si niri no contesta; null si no hay ninguna

    function preguntar() { if (!sock.connected) sock.connected = true; }
    function contestar(nombre) {
        sock.connected = false;
        const lista = Array.from(Quickshell.screens);
        foco.hallada(lista.find(p => p.name === nombre) ?? lista[0] ?? null);
    }
    Socket {
        id: sock
        path: Quickshell.env("NIRI_SOCKET")
        onConnectedChanged: if (connected) { write('"FocusedOutput"\n'); flush(); }
        onError: foco.contestar("")
        parser: SplitParser {
            onRead: linea => {
                let nombre = "";
                try { nombre = JSON.parse(linea).Ok.FocusedOutput.name; } catch (e) {}
                foco.contestar(nombre);
            }
        }
    }
}
