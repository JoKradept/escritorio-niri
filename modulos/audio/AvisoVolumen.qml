import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.nucleo

// Aviso al cambiar volumen o brillo con las teclas: las perillas de Super+A, con la que se movio resaltada, en la pantalla con foco.
//   qs -c escritorio ipc call brillo subir|bajar      (y volumen subir|bajar)
// Si otro programa cambia el volumen tambien sale: se vigilan la salida y el microfono predeterminados.
Scope {
    id: avisador

    readonly property bool activo: Preferencias.leer("volumenes.aviso", true) === true
    property string movida: ""          // "salida", "micro", "brillo" o "" (nada)
    property bool saliendo: false
    property var pantalla: null         // null: no hay ventana

    function mostrar(que) {
        if (!activo) return;
        if (que === "brillo" ? Paneles.conBrillo > 0 : Paneles.conVolumen > 0 || Date.now() - Paneles.volumenPuesto < 300) return;
        movida = que;
        saliendo = false;
        despedida.stop();
        espera.restart();
        if (!pantalla) enfocada.preguntar();
    }
    function irse() {
        espera.stop();
        saliendo = true;
        despedida.start();
    }
    // Se abrio el panel o una ventanita que ya lo muestra.
    readonly property bool sobra: (movida === "brillo" ? Paneles.conBrillo : Paneles.conVolumen) > 0
    onSobraChanged: if (sobra && movida !== "") irse()
    Timer {
        id: espera
        interval: 1500
        onTriggered: {
            if (avisador.movida === "brillo" && Brillo.leyendo) { restart(); return; }    // ddcutil tarda la primera vez
            avisador.irse();
        }
    }
    Timer {
        id: despedida
        interval: 200
        onTriggered: { avisador.pantalla = null; avisador.movida = ""; avisador.saliendo = false; }
    }

    // La primera tecla de brillo tarda en leer: el plazo cuenta desde que hay dato.
    Connections {
        target: Brillo
        function onLeidoChanged() { if (Brillo.leido && avisador.movida === "brillo" && !avisador.saliendo) espera.restart(); }
    }

    // La pantalla con foco, como Lanzador.
    PantallaFoco { id: enfocada; onHallada: p => { if (avisador.movida !== "") avisador.pantalla = p; } }

    IpcHandler {
        target: "volumen"
        function subir(): void { Volumen.mover(Preferencias.leer("volumenes.paso", 5) / 100); avisador.mostrar("salida"); }
        function bajar(): void { Volumen.mover(-Preferencias.leer("volumenes.paso", 5) / 100); avisador.mostrar("salida"); }
    }
    IpcHandler {
        target: "brillo"
        function subir(): void { Brillo.tecla(0.1); avisador.mostrar("brillo"); }
        function bajar(): void { Brillo.tecla(-0.1); avisador.mostrar("brillo"); }
    }

    // Avisa si cambia el mismo aparato que ya se conocia: al arrancar o al cambiar de salida solo anota.
    component Vigia: Scope {
        property var nodo
        property bool soloSilencio: false
        property string antes: ""
        readonly property string ahora: nodo && nodo.ready && nodo.audio
            ? nodo.id + " " + nodo.audio.muted + (soloSilencio ? "" : " " + Math.round(nodo.audio.volume * 100)) : ""
        signal cambio
        onAhoraChanged: {
            const mismo = ahora !== "" && antes.startsWith(nodo.id + " ") && ahora !== antes;
            antes = ahora;
            if (mismo) cambio();
        }
    }
    // Solo los predeterminados: vincular flujos cortos reinicia la conexion (ver nucleo/Flujos.qml).
    PwObjectTracker { objects: avisador.activo ? [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n) : [] }
    Vigia { nodo: Pipewire.defaultAudioSink; onCambio: avisador.mostrar("salida") }
    Vigia { nodo: Pipewire.defaultAudioSource; soloSilencio: true; onCambio: avisador.mostrar("micro") }

    LazyLoader {
        active: avisador.pantalla !== null
        PanelWindow {
            screen: avisador.pantalla
            anchors { top: true; bottom: true; left: true }
            implicitWidth: 420
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-volumenes-privado"    // no sale en lo que se graba
            mask: Region {}
            PerillasPantalla {
                anchors.fill: parent
                aviso: true
                movida: avisador.movida
                saliendo: avisador.saliendo
                Component.onCompleted: if (!Brillo.leido) Brillo.leer()
            }
        }
    }
}
