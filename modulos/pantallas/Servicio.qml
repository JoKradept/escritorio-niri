pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo

// Conexion con el servicio `pantallas` (~/.local/bin/pantallas).
// Se suscribe al socket y guarda el ultimo estado completo que manda.
Singleton {
    id: servicio

    property var estado: null
    property bool conectado: sock.connected
    property string error: ""
    property int restante: 0   // segundos para confirmar; 0 = nada pendiente

    readonly property var pantallas: estado ? estado.pantallas : []
    readonly property bool pendiente: estado !== null && estado.por_confirmar !== null
    readonly property bool guardado: estado !== null && estado.guardado

    function enviar(mensaje) {
        if (!sock.connected) {
            error = "El servicio pantallas no responde";
            return;
        }
        sock.write(JSON.stringify(mensaje) + "\n");
        sock.flush();
    }
    function poner(pantalla, cambios) {
        const m = { cmd: "poner", pantalla: pantalla, cambios: cambios };
        if (cambios.encendida === false) apagando(m, pantallas.filter(p => p.encendida && p.id !== pantalla));
        else enviar(m);
    }
    // Si el cambio apaga la pantalla donde esta el menu, primero se muda y luego se manda. Va a la
    // principal o, si es la que se apaga, a la que el servicio hara principal (mismo orden: externas antes).
    function apagando(mensaje, quedan) {
        const destino = quedan.find(p => p.principal) ?? quedan.find(p => !p.laptop) ?? quedan[0];
        if (Paneles.activo === "" || !destino || quedan.some(p => p.puerto === Paneles.pantalla)) return enviar(mensaje);
        Paneles.preferida = destino.puerto;
        // Todavia apagada: el servicio la prende antes de apagar las otras, y Lanzador se muda solo.
        if (!destino.encendida) return enviar(mensaje);
        mudanza.mensaje = mensaje;
        mudanza.paso = 0;
        mudanza.interval = 1;       // fuera del clic: el boton que lo pidio se va a destruir
        mudanza.restart();
    }
    Timer {
        id: mudanza
        property var mensaje: null
        property int paso: 0
        onTriggered: {
            if (paso === 0) {
                Paneles.mudar(Paneles.preferida);
                paso = 1;
                interval = 450;     // lo que tarda en verse alla
                restart();
            } else servicio.enviar(mensaje);
        }
    }
    function confirmar() { enviar({ cmd: "confirmar" }); }
    function deshacer() { enviar({ cmd: "deshacer" }); }
    function principal(pantalla) { enviar({ cmd: "principal", pantalla: pantalla }); }
    function olvidar() { enviar({ cmd: "olvidar" }); }
    function modo(m) {
        apagando({ cmd: "modo", modo: m }, pantallas.filter(p => m === "laptop" ? p.laptop : m === "externas" ? !p.laptop : true));
    }

    // Modos rapidos que tienen sentido con las pantallas conectadas.
    readonly property var modos: {
        const hayLaptop = pantallas.some(p => p.laptop);
        const hayExternas = pantallas.some(p => !p.laptop);
        const lista = [];
        if (pantallas.length > 1) {
            lista.push({ valor: "extender", texto: "Extender", icono: "󰍺" });
            lista.push({ valor: "duplicar", texto: "Duplicar", icono: "󰆏" });
        }
        if (hayLaptop && hayExternas) {
            lista.push({ valor: "externas", texto: "Solo externas", icono: "󰍹" });
            lista.push({ valor: "laptop", texto: "Solo laptop", icono: "󰌢" });
        }
        return lista;
    }
    readonly property string modoActual: {
        const encendidas = pantallas.filter(p => p.encendida);
        if (!encendidas.length) return "";
        if (encendidas.some(p => p.espejo)) return "duplicar";
        if (encendidas.length === pantallas.length && pantallas.length > 1) return "extender";
        if (encendidas.every(p => p.laptop)) return "laptop";
        if (encendidas.every(p => !p.laptop)) return "externas";
        return "";
    }
    function recibir(linea) {
        let r;
        try {
            r = JSON.parse(linea);
        } catch (e) {
            return;
        }
        if (!r.ok) {
            error = r.error || "Error desconocido";
            error = error.charAt(0).toUpperCase() + error.slice(1);
            borrarError.restart();
            return;
        }
        estado = r;
        restante = r.por_confirmar ?? 0;
        if (restante > 0) cuenta.restart(); else cuenta.stop();
    }

    Socket {
        id: sock
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/pantallas.sock"
        connected: true
        onConnectedChanged: {
            if (connected) {
                write('{"cmd":"suscribir"}\n');
                flush();
            } else {
                reconectar.start();
            }
        }
        onError: reconectar.start()
        parser: SplitParser {
            onRead: linea => servicio.recibir(linea)
        }
    }

    Timer {
        id: reconectar
        interval: 2000
        onTriggered: if (!sock.connected) sock.connected = true
    }
    Timer {
        id: cuenta
        interval: 1000
        repeat: true
        onTriggered: {
            servicio.restante = Math.max(0, servicio.restante - 1);
            if (servicio.restante === 0) stop();
        }
    }
    Timer {
        id: borrarError
        interval: 5000
        onTriggered: servicio.error = ""
    }
}
