import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.nucleo

// Las perillas de Super+A sin abrir el panel: al cambiar volumen o brillo (con la que se movio resaltada, en la pantalla
// con foco) y al dejar el raton en la orilla. Se pueden mover, y se quedan mientras el raton este encima.
//   qs -c escritorio ipc call brillo subir|bajar      (y volumen subir|bajar)
// Si otro programa cambia el volumen tambien sale: se vigilan la salida y el microfono predeterminados.
Scope {
    id: avisador

    readonly property bool activo: Preferencias.leer("volumenes.aviso", true) === true
    property string movida: ""          // "salida", "micro", "brillo", "orilla" (ninguna) o "" (nada)
    property bool saliendo: false
    property var pantalla: null         // null: no hay ventana

    function mostrar(que) {
        if (!activo) return;
        if (que === "brillo" ? Paneles.conBrillo > 0 : Paneles.conVolumen > 0 || Date.now() - Paneles.volumenPuesto < 300) return;
        ver(que);
        if (!pantalla) enfocada.preguntar();
    }
    function ver(que) {
        movida = que;
        saliendo = false;
        despedida.stop();
        espera.interval = 1500;
        espera.restart();
    }
    readonly property string orilla: Preferencias.leer("volumenes.orilla", "izquierda")
    function asomar(donde) {
        if (Paneles.activo === "audio" || movida !== "") return;
        pantalla = donde;
        ver("orilla");
    }
    property bool encima: false
    onEncimaChanged: { espera.interval = encima ? 1500 : 600; espera.restart(); }
    function irse() {
        espera.stop();
        saliendo = true;
        despedida.start();
    }
    // Se abrio el panel o una ventanita que ya lo muestra.
    readonly property bool sobra: movida === "orilla" || encima ? Paneles.activo === "audio" : (movida === "brillo" ? Paneles.conBrillo : Paneles.conVolumen) > 0
    onSobraChanged: if (sobra && movida !== "") irse()
    Timer {
        id: espera
        interval: 1500
        onTriggered: {
            if (avisador.encima) return;        // al quitar el raton empieza de nuevo
            if (avisador.movida === "brillo" && Brillo.leyendo) { restart(); return; }    // ddcutil tarda la primera vez
            avisador.irse();
        }
    }
    Timer {
        id: despedida
        interval: 200
        onTriggered: { avisador.pantalla = null; avisador.encima = false; avisador.movida = ""; avisador.saliendo = false; }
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
    PwObjectTracker { objects: avisador.activo || avisador.pantalla ? [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n) : [] }
    Vigia { nodo: Pipewire.defaultAudioSink; onCambio: avisador.mostrar("salida") }
    Vigia { nodo: Pipewire.defaultAudioSource; soloSilencio: true; onCambio: avisador.mostrar("micro") }

    LazyLoader {
        active: avisador.pantalla !== null
        PanelWindow {
            screen: avisador.pantalla
            anchors { top: true; bottom: true; left: !perillas.derecha; right: perillas.derecha }
            implicitWidth: 420
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-volumenes-privado"    // no sale en lo que se graba
            mask: Region { item: avisador.saliendo ? null : tocable }
            // Solo la columna de circulos (y su pedazo de orilla, de donde viene el raton): lo demas sigue siendo de la ventana de abajo.
            Item {
                id: tocable
                readonly property real alto: Math.max(perillas.alto + 40, avisador.movida === "orilla" ? parent.height * avisador.tramo : 0)
                x: perillas.derecha ? parent.width - width : 0
                y: (parent.height - height) / 2
                width: 165
                height: alto
            }
            HoverHandler { onHoveredChanged: avisador.encima = hovered }
            PerillasPantalla {
                id: perillas
                anchors.fill: parent
                aviso: true
                movida: avisador.movida
                saliendo: avisador.saliendo
                Component.onCompleted: if (!Brillo.leido) Brillo.leer()
            }
        }
    }

    // La orilla: una tira que espera al raton, en la parte de en medio (arriba es de la barra). Va debajo de lo que este a
    // pantalla completa: en un juego o un video no estorba. Siempre abierta: crear una ventana detiene la UI unos 30 ms (NVIDIA).
    readonly property real tramo: 0.6
    readonly property int demora: Preferencias.leer("volumenes.espera", 250)
    Variants {
        model: avisador.orilla === "ninguna" ? [] : Quickshell.screens
        PanelWindow {
            id: tira
            required property var modelData
            readonly property bool derecha: avisador.orilla === "derecha"
            // Si ahi sigue otra pantalla el raton no topa: un poco mas ancha, para atinarle. Con la interfaz a otra escala
            // los anchos vienen divididos y los lugares no: solo se compara cual va antes.
            readonly property bool union: Quickshell.screens.some(s => derecha ? s.x > modelData.x : s.x < modelData.x)
            screen: modelData
            anchors { left: !derecha; right: derecha }
            implicitWidth: union ? 6 : 2
            implicitHeight: Math.round(modelData.height * avisador.tramo)
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "escritorio-orilla"
            HoverHandler { onHoveredChanged: if (hovered) llega.restart(); else llega.stop() }
            Timer { id: llega; interval: Math.max(1, avisador.demora); onTriggered: avisador.asomar(tira.modelData) }
        }
    }
}
