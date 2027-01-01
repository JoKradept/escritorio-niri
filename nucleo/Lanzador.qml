import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo

// Abre y cierra el panel de un modulo por IPC, en la pantalla con foco de niri.
//   qs -c escritorio ipc call <nombre> alternar|abrir|cerrar
Scope {
    id: lanzador

    required property string nombre
    property Component panel
    property bool abierto: false
    property var pantalla: null
    // Si es true, el atajo con el panel ya abierto no lo cierra: emite `repetido`.
    property bool repite: false
    property bool encima: false         // sobre el menu o el portapapeles abierto, sin cerrarlo
    signal repetido

    // Al cerrar, el panel sigue vivo un instante para irse con su animacion. Si se vuelve a
    // abrir en ese momento, regresa desde donde iba. El panel puede tener `saliendo`.
    property int tarda: Movimiento.ms(300)             // cuanto dura esa animacion
    property bool saliendo: false
    onAbiertoChanged: {
        saliendo = !abierto;
        if (cargador.item && cargador.item.saliendo !== undefined) cargador.item.saliendo = saliendo;
        if (saliendo) despedida.restart(); else despedida.stop();
    }
    Timer { id: despedida; interval: lanzador.tarda; onTriggered: lanzador.saliendo = false }

    function abrir() {
        if (!abierto) enfocada.running = true;
    }
    function cerrar() {
        abierto = false;
        Paneles.quitar(nombre);
    }
    function alternar() {
        if (abierto && repite) repetido();
        else abierto ? cerrar() : abrir();
    }

    // Pasar el panel abierto a otra pantalla. Se crea de nuevo: la ventana de una pantalla que se
    // apago ya no sirve. `mudando` avisa antes, para guardar lo que haga falta.
    signal mudando
    function mudar(destino) {
        mudando();
        rehacer.restart();
        pantalla = destino;
        Paneles.pantalla = destino.name;
    }
    Timer { id: rehacer; interval: 30 }

    IpcHandler {
        target: lanzador.nombre
        function alternar(): void { lanzador.alternar(); }
        function abrir(): void { lanzador.abrir(); }
        function cerrar(): void { lanzador.cerrar(); }
    }

    Process {
        id: enfocada
        command: ["niri", "msg", "--json", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                let nombre = "";
                try {
                    nombre = JSON.parse(text).name;
                } catch (e) {}
                const lista = Quickshell.screens;
                lanzador.pantalla = lista.length ? lista[0] : null;
                for (let i = 0; i < lista.length; i++)
                    if (lista[i].name === nombre) lanzador.pantalla = lista[i];
                const aqui = lanzador.pantalla?.name ?? "";
                Paneles.debajo = lanzador.encima && Paneles.bajoBarra && Paneles.pantalla === aqui ? Paneles.activo : "";
                Paneles.pantalla = aqui;
                Paneles.activo = lanzador.nombre;
                lanzador.abierto = true;
            }
        }
    }

    // Si se abre otro panel, este se cierra.
    Connections {
        target: Paneles
        function onActivoChanged() {
            if (Paneles.activo !== lanzador.nombre && Paneles.debajo !== lanzador.nombre) lanzador.abierto = false;
        }
        function onPedido(nombre) {
            if (nombre === lanzador.nombre) lanzador.abrir();
        }
        function onMudar(puerto) {
            const p = Array.from(Quickshell.screens).find(p => p.name === puerto);
            if (lanzador.abierto && p && p !== lanzador.pantalla) lanzador.mudar(p);
        }
    }

    // Si la pantalla del panel se apaga o se desconecta, el panel se pasa a otra.
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (!lanzador.abierto) return;
            const lista = Array.from(Quickshell.screens);
            if (lista.includes(lanzador.pantalla)) return;
            if (lista.length) lanzador.mudar(lista.find(p => p.name === Paneles.preferida) ?? lista[0]);
            else lanzador.cerrar();
        }
    }

    // Lo que dejo el panel no se junta solo hasta que hace falta mas memoria.
    Timer { id: barrido; interval: 1000; onTriggered: gc() }
    LazyLoader {
        id: cargador
        onActiveChanged: if (active) barrido.stop(); else barrido.restart()
        active: (lanzador.abierto || lanzador.saliendo) && !rehacer.running
        component: lanzador.panel
    }
}
