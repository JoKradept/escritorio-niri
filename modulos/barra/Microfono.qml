import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.nucleo

// Ventanita del microfono: volumen y por donde entra el sonido. Apagarlo lo silencia; clic en un aparato lo vuelve el predeterminado.
Cajon {
    id: panel
    seccion: "audio"
    property var uso                // Uso: que apps lo tienen abierto, y la camara
    Component.onCompleted: Paneles.conVolumen++
    Component.onDestruction: Paneles.conVolumen--

    readonly property var entradas: Pipewire.nodes.values.filter(n => n.audio !== null && !n.isStream && !n.isSink && !(n.name || "").endsWith(".monitor"))
    readonly property var entrada: Pipewire.defaultAudioSource
    // Lo que se pidio con un clic: se marca al instante, sin esperar a PipeWire.
    property var entradaPedida: null
    onEntradaChanged: entradaPedida = null
    PwObjectTracker { objects: panel.entradas }

    function nombre(n) {
        if (!n) return "";
        const d = n.description || n.nickname || n.name || "";
        if (/^Built-in Audio/i.test(d)) return "Micrófono de la laptop";
        return d.replace(/\s+(Analog|Digital)\s+(Stereo|Surround.*)(\s*\(.*\))?$/i, "").replace(/\s+Mono(-fallback)?$/i, "");
    }
    function iconoDe(n) {
        const t = (n.name || "") + " " + (n.description || "");
        return /head|auric|audíf/i.test(t) ? "󰋋" : /bluez|blue/i.test(t) ? "󰂰"
             : /usb/i.test(t) ? "󰕓" : "󰍬";
    }
    Rubro {
        mostrar: panel.uso.apps.length > 0
        titulo: "En uso"
        plegable: false
        Repeater {
            model: panel.uso.apps
            Renglon {
                required property var modelData
                pulsable: false
                icono: modelData.camara ? "󰄀" : "󰍬"
                tono: Tema.exito
                elegida: true
                texto: modelData.n
                detalle: panel.uso.dice(modelData)
            }
        }
        BotonCajon {
            visible: panel.uso.conMicro.length > 0 && (panel.entrada?.audio ?? null) !== null
            Layout.fillWidth: true
            texto: panel.entrada?.audio?.muted ? "Activar el micrófono" : "Silenciar el micrófono"
            onPulsado: panel.entrada.audio.muted = !panel.entrada.audio.muted
        }
    }
    Aparece { mostrar: (panel.entrada?.audio ?? null) === null; NotaCajon { text: "No hay micrófono." } }
    Rubro {
        mostrar: (panel.entrada?.audio ?? null) !== null
        titulo: "Micrófono"
        interruptor: true
        prendido: !(panel.entrada?.audio?.muted ?? true)
        onAlternado: panel.entrada.audio.muted = prendido
        RenglonBarra {
            icono: apagado ? "󰍭" : "󰍬"
            apagado: panel.entrada?.audio?.muted ?? false
            ayuda: apagado ? "Activar el micrófono" : "Silenciar el micrófono"
            texto: "Volumen"
            valor: panel.entrada?.audio?.volume ?? 0
            onMovido: v => { if (panel.entrada?.audio) panel.entrada.audio.volume = v; }
            onAlternado: if (panel.entrada?.audio) panel.entrada.audio.muted = !panel.entrada.audio.muted
        }
        Rubro {
            mostrar: panel.entradas.length > 0
            anidado: true
            titulo: "Entrada"
            cuenta: panel.entradas.length
            Vivos {
                clave: n => n.id
                valores: panel.entradas
                Renglon {
                    required property var modelData
                    icono: panel.iconoDe(modelData)
                    texto: panel.nombre(modelData)
                    elegida: modelData === (panel.entradaPedida ?? panel.entrada)
                    onPulsada: { panel.entradaPedida = modelData; Pipewire.preferredDefaultAudioSource = modelData; }
                }
            }
        }
    }
}
