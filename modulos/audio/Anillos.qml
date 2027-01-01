import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.nucleo
import "util.js" as Util

// Aviso al cambiar volumen o brillo con las teclas: un anillo a la derecha de la pantalla con foco.
//   qs -c escritorio ipc call brillo subir|bajar
// El volumen no necesita IPC: se vigila la salida y el microfono predeterminados.
Scope {
    id: anillos

    readonly property bool activo: Preferencias.leer("volumenes.aviso", true) === true
    property string sonido: ""          // "salida", "micro" o "" (nada)
    property bool brillo: false
    property bool saliendo: false
    property var pantalla: null         // null: no hay ventana

    function mostrar(que) {
        if (!activo) return;
        if (que === "brillo") {
            if (Paneles.conBrillo > 0) return;
            brillo = true;
        } else {
            if (Paneles.conVolumen > 0 || Date.now() - Paneles.volumenPuesto < 300) return;
            sonido = que;
        }
        saliendo = false;
        despedida.stop();
        espera.restart();
        if (!pantalla) enfocada.running = true;
    }
    Timer {
        id: espera
        interval: 1500
        onTriggered: {
            if (anillos.brillo && Brillo.leyendo) { restart(); return; }    // ddcutil tarda la primera vez
            anillos.saliendo = true;
            despedida.start();
        }
    }
    Timer {
        id: despedida
        interval: 200
        onTriggered: { anillos.pantalla = null; anillos.sonido = ""; anillos.brillo = false; anillos.saliendo = false; }
    }

    // La primera tecla de brillo tarda en leer: el plazo cuenta desde que hay dato.
    Connections {
        target: Brillo
        function onLeidoChanged() { if (Brillo.leido && anillos.brillo && !anillos.saliendo) espera.restart(); }
    }

    // La pantalla con foco, como Lanzador.
    Process {
        id: enfocada
        command: ["niri", "msg", "--json", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                let nombre = "";
                try { nombre = JSON.parse(text).name; } catch (e) {}
                const lista = Array.from(Quickshell.screens);
                if (anillos.sonido !== "" || anillos.brillo)
                    anillos.pantalla = lista.find(p => p.name === nombre) ?? lista[0] ?? null;
            }
        }
    }

    IpcHandler {
        target: "brillo"
        function subir(): void { Brillo.tecla(0.1); anillos.mostrar("brillo"); }
        function bajar(): void { Brillo.tecla(-0.1); anillos.mostrar("brillo"); }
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
    // Solo los predeterminados: vincular flujos cortos reinicia la conexion (ver Flujos.qml).
    PwObjectTracker { objects: anillos.activo ? [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n) : [] }
    Vigia { nodo: Pipewire.defaultAudioSink; onCambio: anillos.mostrar("salida") }
    Vigia { nodo: Pipewire.defaultAudioSource; soloSilencio: true; onCambio: anillos.mostrar("micro") }

    LazyLoader {
        active: anillos.pantalla !== null && (anillos.sonido !== "" || Brillo.monitores.length > 0)
        PanelWindow {
            id: ventana
            screen: anillos.pantalla
            anchors { top: true; bottom: true; right: true }
            implicitWidth: 420
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-anillo-privado"    // no sale en lo que se graba
            mask: Region {}

            Resorte { id: entra; inicio: 0; meta: anillos.saliendo ? 0 : 1; respuesta: anillos.saliendo ? 0.16 : 0.24; freno: anillos.saliendo ? 1 : 0.8 }

            Rectangle {
                anchors.fill: parent
                opacity: Math.min(1, entra.valor)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: Tema.velar(0.7, "volumenes.sombra") }
                }
            }

            // Un anillo con su etiqueta a la izquierda.
            component Renglon: Item {
                property alias anillo: perilla
                property string etiqueta: ""
                property int letra: 22
                width: ventana.width
                height: perilla.height
                Perilla {
                    id: perilla
                    anillo: true
                    soloVer: true
                    // Centro comun a 140 de la orilla, como en el diseno.
                    x: parent.width - 140 - width / 2
                }
                Text {
                    anchors.right: perilla.left
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: perilla.x - 24
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.WordWrap
                    text: parent.etiqueta
                    color: "#ffffff"
                    font.family: Tema.fuente
                    font.pixelSize: parent.letra
                    font.weight: Font.Bold
                    style: Text.Raised
                    styleColor: "#000000"
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 26
                opacity: Math.min(1, entra.valor)
                transform: Translate { x: (1 - entra.valor) * 220 }

                Renglon {
                    readonly property bool micro: anillos.sonido === "micro"
                    readonly property var nodo: micro ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink
                    readonly property bool callado: nodo?.audio?.muted ?? false
                    visible: anillos.sonido !== ""
                    etiqueta: micro ? (callado ? "Micrófono apagado" : "Micrófono") : (callado ? "Silencio" : "Volumen")
                    anillo.tamano: 180
                    anillo.tono: Tema.azul
                    anillo.valor: nodo?.audio?.volume ?? 0
                    anillo.apagada: callado
                    anillo.icono: Util.iconoVolumen(1, false, micro)
                    anillo.iconoApagada: Util.iconoVolumen(1, true, micro)
                }
                Renglon {
                    visible: anillos.brillo && Brillo.monitores.length > 0
                    etiqueta: "Brillo"
                    letra: 18
                    anillo.tamano: 120
                    anillo.tono: Tema.amarillo
                    anillo.valor: Brillo.promedio
                    anillo.icono: "󰖨"
                }
            }
        }
    }
}
