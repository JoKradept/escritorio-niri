pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo
import "juego.js" as Reglas

// Modo juego: se prende solo con un juego a pantalla completa, o a mano (boton de avisos, `juego alternar`).
// Cada efecto lo aplica quien lo tiene, mirando `callar`, `quieto`, `nitido` y `despierto`.
Singleton {
    id: juego

    function entrada(appId) { return appId ? DesktopEntries.heuristicLookup(appId) : null; }     // vacio coincidiria con cualquiera
    function es(t) { return t.fullscreen && Reglas.esJuego(t.appId, entrada(t.appId)?.categories); }
    readonly property var ventana: {
        DesktopEntries.applications.values;     // se vuelve a mirar cuando terminan de leerse
        return ToplevelManager.toplevels.values.find(es) ?? null;
    }
    property bool hayJuego: false
    // 2 s para entrar y para salir: cambiar de ventana no parpadea.
    Timer { interval: 2000; running: (juego.ventana !== null) !== juego.hayJuego; onTriggered: juego.hayJuego = juego.ventana !== null }
    onHayJuegoChanged: if (!hayJuego) temporal.apagado = false

    // Se olvida al reiniciar. `apagado`: lo quitaron a mano; dura hasta que el juego salga.
    PersistentProperties { id: temporal; reloadableId: "modo-juego"; property bool manual: false; property bool apagado: false }
    readonly property bool automatico: Preferencias.leer("juego.automatico", true)
    readonly property bool solo: automatico && hayJuego && !temporal.apagado
    readonly property bool activo: temporal.manual || solo

    property string app: ""                 // nombre del juego; vacio si se prendio a mano sin juego
    onVentanaChanged: if (ventana) app = entrada(ventana.appId)?.name ?? ventana.appId
    readonly property string titulo: "Modo juego" + (hayJuego && app ? " · " + app : "")

    function efecto(clave) { return activo && Preferencias.leer("juego." + clave, true); }
    readonly property bool callar: efecto("avisos")
    readonly property bool quieto: efecto("animaciones")
    readonly property bool nitido: efecto("desenfoque")
    // Solo mientras se juega: bloqueado, niri no deja ninguna ventana activa.
    readonly property var activa: ToplevelManager.activeToplevel
    readonly property bool despierto: efecto("despierto") && activa !== null && (temporal.manual || es(activa))

    function alternar() {
        if (activo) {
            temporal.manual = false;
            temporal.apagado = hayJuego || ventana !== null;
        } else {
            temporal.apagado = false;
            if (!solo) temporal.manual = true;
        }
    }

    IpcHandler {
        target: "juego"
        function alternar(): void { juego.alternar(); }
        function estado(): string { return juego.activo ? juego.titulo : "apagado"; }
    }
}
