import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.nucleo

// Servidor de notificaciones (solo puede haber uno en la sesion) y su estado.
// Modos: "normal" (el aviso completo), "discreto" (solo una senal de que llego algo, sin app ni
// contenido) y "nomolestar" (nada en pantalla: solo se resalta el boton de la barra).
// `privado`: los avisos y el panel no salen en lo que se graba o comparte (regla de niri por namespace).
Scope {
    id: avisos

    property string modo: "normal"
    property bool privado: true
    // Apps silenciadas: sus notificaciones se guardan en el panel, pero no salen en pantalla.
    property var silenciadas: []
    property var recibidas: ({})     // id -> cuando llego (para "hace 5 min")
    property var plegadas: ({})      // id -> true/false si el usuario la plego o la abrio, en pantalla o en el panel
    property var nuevos: []          // los que estan en pantalla ahora (globos)
    property var llegadas: ({})      // id -> ms en que llego: cada globo se va 6 s despues (urgentes, no)
    property int sinVer: 0           // llegaron desde la ultima vez que se abrio el panel
    readonly property var lista: servidor.trackedNotifications.values
    readonly property var grupos: {
        const g = {};
        for (const n of lista) {
            const app = (n.appName || "Sistema").replace(/ \(deleted\)$/, "");
            (g[app] = g[app] ?? []).push(n);
        }
        return Object.keys(g).map(app => ({ app: app, avisos: g[app].slice().reverse() }))
                     .sort((a, b) => b.avisos[0].id - a.avisos[0].id);
    }
    readonly property string sufijo: privado ? "-privado" : ""

    // ---- lo que se recuerda
    FileView {
        id: archivo
        path: Quickshell.statePath("avisos.json")
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (["normal", "discreto", "nomolestar"].includes(d.modo)) avisos.modo = d.modo;
                if (typeof d.privado === "boolean") avisos.privado = d.privado;
                if (Array.isArray(d.silenciadas)) avisos.silenciadas = d.silenciadas;
            } catch (e) {}
        }
    }
    function guardar() { archivo.setText(JSON.stringify({ modo: modo, privado: privado, silenciadas: silenciadas }) + "\n"); }
    property string previo: "normal"        // al que se regresa al quitar "no molestar"
    function ponerModo(m) { if (m === "nomolestar" && modo !== m) previo = modo; modo = m; guardar(); if (m !== "normal") nuevos = []; }
    function ponerPrivado(si) { privado = si; guardar(); }
    function nombreDe(n) { return (n.appName || "Sistema").replace(/ \(deleted\)$/, ""); }
    function silenciar(app) {
        if (!silenciadas.includes(app)) silenciadas = [...silenciadas, app];
        nuevos = nuevos.filter(n => nombreDe(n) !== app);
        guardar();
    }
    function quitarSilencio(app) { silenciadas = silenciadas.filter(a => a !== app); guardar(); }

    function visto() { sinVer = 0; }
    function quitar(n) { nuevos = nuevos.filter(x => x !== n); }
    // Retenida: con el cursor encima o escribiendo una respuesta. No se va sola hasta soltarla,
    // y al soltarla le vuelven a contar sus segundos.
    readonly property int duracion: Preferencias.leer("notificaciones.duracion", 6) * 1000     // ms en pantalla
    readonly property int maximo: Preferencias.leer("notificaciones.maximo", 4)                 // a la vez
    readonly property int historial: Preferencias.leer("notificaciones.historial", 0)           // 0: todas
    // No molestar solo mientras dura: juego o app a pantalla completa, o compartiendo. Las urgentes salen igual.
    property bool compartiendo: false
    readonly property bool callarCompleta: Preferencias.leer("notificaciones.enCompleta", false) === true
    readonly property bool callarCompartiendo: Preferencias.leer("notificaciones.alCompartir", false) === true
    readonly property bool callada: Juego.callar || (callarCompleta && (ToplevelManager.activeToplevel?.fullscreen ?? false)) || (callarCompartiendo && compartiendo)
    onCalladaChanged: if (callada) nuevos = nuevos.filter(n => n.urgency === NotificationUrgency.Critical)
    // Se aplica al llegar otra: cambiar el ajuste no borra nada solo.
    function recortar() {
        if (historial <= 0 || lista.length <= historial) return;
        const viejas = lista.filter(n => n.urgency !== NotificationUrgency.Critical).sort((a, b) => a.id - b.id);
        for (const n of viejas.slice(0, lista.length - historial)) { quitar(n); n.dismiss(); }
    }
    property var retenidos: []
    function retener(n, si) {
        retenidos = si ? [...retenidos.filter(x => x !== n.id), n.id] : retenidos.filter(x => x !== n.id);
        if (!si) llegadas[n.id] = Date.now();
    }
    function cerrar(n) { quitar(n); if (lista.includes(n)) n.dismiss(); }     // su app pudo retirarla antes
    function cerrarGrupo(app) { for (const n of lista.filter(x => (x.appName || "Sistema").replace(/ \(deleted\)$/, "") === app)) n.dismiss(); }
    // Borrarlas despues de `ms`, cuando ya se fueron de la vista. Vive aqui y no en el panel: si el
    // panel se cierra antes, igual se borran. Solo esas: las que lleguen mientras tanto se quedan.
    function cerrarTras(cuales, ms) { espera.createObject(avisos, { ids: cuales.map(n => n.id), interval: Math.max(1, ms) }); }
    Component {
        id: espera
        Timer {
            property var ids: []
            running: true
            onTriggered: {
                avisos.nuevos = avisos.nuevos.filter(n => !ids.includes(n.id));
                for (const n of avisos.lista.filter(n => ids.includes(n.id))) n.dismiss();
                destroy();
            }
        }
    }
    function cerrarTodas() { nuevos = []; for (const n of [...lista]) n.dismiss(); }

    // Para la pantalla de bloqueo, que es otro proceso: de que app son y cuantas. El texto no se manda.
    SocketServer {
        active: true
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-avisos.sock"
        handler: Socket {
            id: oyente
            function contar() {
                write(JSON.stringify(avisos.grupos.map(g => ({ app: g.app, cuantas: g.avisos.length, cuando: avisos.recibidas[g.avisos[0].id] ?? 0 }))) + "\n");
                flush();
            }
            onConnectedChanged: if (connected) contar()
            property var vigia: Connections { target: avisos; function onGruposChanged() { if (oyente.connected) oyente.contar(); } }
        }
    }

    IpcHandler {
        target: "avisos"
        function modo(m: string): void { if (["normal", "discreto", "nomolestar"].includes(m)) avisos.ponerModo(m); }
        function siguiente(): void {
            const orden = ["normal", "discreto", "nomolestar"];
            avisos.ponerModo(orden[(orden.indexOf(avisos.modo) + 1) % 3]);
        }
        function limpiar(): void { avisos.cerrarTodas(); }
    }

    NotificationServer {
        id: servidor
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        persistenceSupported: true
        inlineReplySupported: true
        onNotification: n => {
            n.tracked = true;
            avisos.recibidas[n.id] = Date.now();
            avisos.sinVer += 1;
            // En no molestar no sale nada en pantalla: solo cuenta para el boton de la barra.
            // Urgentes salen aunque la app este silenciada.
            if (avisos.modo !== "nomolestar" && (!avisos.callada && !avisos.silenciadas.includes(avisos.nombreDe(n)) || n.urgency === NotificationUrgency.Critical)) {
                avisos.llegadas[n.id] = Date.now();
                Sonidos.toca(n.urgency === NotificationUrgency.Critical ? "notification-error" : "notification-default");
                avisos.nuevos = [n, ...avisos.nuevos].slice(0, avisos.maximo);
            }
            Qt.callLater(avisos.recortar);
        }
    }
    Timer {
        running: avisos.nuevos.length > 0
        repeat: true
        interval: 500
        // La tarjeta se va sola al acabarse su tiempo; esto es el respaldo (y lo que quita la senal discreta).
        onTriggered: {
            const ahora = Date.now();
            const quedan = avisos.nuevos.filter(n => n.urgency === NotificationUrgency.Critical || avisos.retenidos.includes(n.id) || ahora - (avisos.llegadas[n.id] ?? 0) < avisos.duracion + 1000);
            if (quedan.length !== avisos.nuevos.length) avisos.nuevos = quedan;
        }
    }
}
