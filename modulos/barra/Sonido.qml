import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.nucleo

// Ventanita de audio: el sonido (volumen, por donde suena y el de cada aplicacion) y los sonidos del escritorio; con
// `parte: "microfono"`, la del microfono; con "todo", juntas (si su boton esta oculto). Apagar una seccion la silencia. Clic en un aparato lo vuelve el predeterminado.
Cajon {
    id: panel
    seccion: "audio"
    property string parte: "todo"           // "sonido", "microfono" o "todo"
    Component.onCompleted: Paneles.conVolumen++
    Component.onDestruction: Paneles.conVolumen--

    readonly property var aparatos: Pipewire.nodes.values.filter(n => n.audio !== null && !n.isStream)
    readonly property var salidas: aparatos.filter(n => n.isSink)
    readonly property var entradas: aparatos.filter(n => !n.isSink && !(n.name || "").endsWith(".monitor"))
    readonly property var flujos: Pipewire.nodes.values.filter(n => n.audio !== null && n.isSink && n.isStream && n.name !== "escritorio-sonidos")
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    // Lo que se pidio con un clic: se marca al instante, sin esperar a PipeWire.
    property var salidaPedida: null
    property var entradaPedida: null
    onSalidaChanged: salidaPedida = null
    onEntradaChanged: entradaPedida = null
    PwObjectTracker { objects: panel.aparatos.concat(panel.flujos) }

    function nombre(n) {
        if (!n) return "";
        if (n.isStream) {
            const p = n.properties || {};
            return (p["application.name"] || n.description || n.name || "").replace(/^PipeWire ALSA \[(.+)\]$/, "$1");
        }
        const d = n.description || n.nickname || n.name || "";
        if (/hdmi/i.test(n.name || "")) return "Bocinas del monitor (HDMI)";
        if (/^Built-in Audio/i.test(d)) return n.isSink ? "Bocinas de la laptop" : "Micrófono de la laptop";
        return d.replace(/\s+(Analog|Digital)\s+(Stereo|Surround.*)(\s*\(.*\))?$/i, "").replace(/\s+Mono(-fallback)?$/i, "");
    }
    function iconoDe(n) {
        const t = (n.name || "") + " " + (n.description || "");
        return /hdmi|displayport/i.test(t) ? "󰍹" : /head|auric|audíf/i.test(t) ? "󰋋" : /bluez|blue/i.test(t) ? "󰂰"
             : /usb/i.test(t) ? "󰕓" : n.isSink ? "󰓃" : "󰍬";
    }
    // Una fila por app (un navegador abre un flujo por pestana).
    readonly property var apps: {
        const g = {};
        for (const n of flujos) {
            const c = nombre(n);
            (g[c] = g[c] || []).push(n);
        }
        return Object.keys(g).sort().map(c => ({ clave: c, nodos: g[c] }));
    }

    Aparece { mostrar: panel.parte !== "microfono" && (panel.salida?.audio ?? null) === null; NotaCajon { text: "No hay salida de sonido." } }
    Rubro {
        mostrar: panel.parte !== "microfono" && (panel.salida?.audio ?? null) !== null
        titulo: "Sonido"
        interruptor: true
        prendido: !(panel.salida?.audio?.muted ?? true)
        onAlternado: panel.salida.audio.muted = prendido
        RenglonBarra {
            icono: apagado ? "󰖁" : "󰕾"
            apagado: panel.salida?.audio?.muted ?? false
            ayuda: apagado ? "Activar el sonido" : "Silenciar"
            texto: "General"
            valor: panel.salida?.audio?.volume ?? 0
            onMovido: v => { if (panel.salida?.audio) panel.salida.audio.volume = v; }
            onAlternado: if (panel.salida?.audio) panel.salida.audio.muted = !panel.salida.audio.muted
        }
        Rubro {
            mostrar: panel.salidas.length > 0
            anidado: true
            titulo: "Salida"
            cuenta: panel.salidas.length
            Vivos {
                clave: n => n.id
                valores: panel.salidas
                Renglon {
                    required property var modelData
                    icono: panel.iconoDe(modelData)
                    texto: panel.nombre(modelData)
                    elegida: modelData === (panel.salidaPedida ?? panel.salida)
                    onPulsada: { panel.salidaPedida = modelData; Pipewire.preferredDefaultAudioSink = modelData; }
                }
            }
        }
        Rubro {
            mostrar: panel.apps.length > 0
            anidado: true
            titulo: "Aplicaciones"
            cuenta: panel.apps.length
            Vivos {
                clave: a => a.clave
                valores: panel.apps
                RenglonBarra {
                    required property var modelData
                    icono: apagado ? "󰖁" : "󰕾"
                    apagado: modelData.nodos[0]?.audio?.muted ?? false
                    ayuda: apagado ? "Activar el sonido" : "Silenciar"
                    texto: modelData.clave
                    predeterminado: 1
                    valor: modelData.nodos[0]?.audio?.volume ?? 0
                    onMovido: v => { for (const n of modelData.nodos) if (n.audio) n.audio.volume = v; }
                    onAlternado: { const si = !apagado; for (const n of modelData.nodos) if (n.audio) n.audio.muted = si; }
                }
            }
        }
    }
    Aparece { mostrar: panel.parte === "microfono" && (panel.entrada?.audio ?? null) === null; NotaCajon { text: "No hay micrófono." } }
    Rubro {
        mostrar: panel.parte !== "sonido" && (panel.entrada?.audio ?? null) !== null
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
    Rubro {
        mostrar: panel.parte !== "microfono"
        titulo: "Sonidos del escritorio"
        interruptor: true
        prendido: Sonidos.perfil !== "mudo"
        onAlternado: Sonidos.prender(!prendido)
        Rubro {
            anidado: true
            titulo: "Volumen de cada uno"
            recogido: true
            Vivos {
                clave: t => t.clave
                // Las canciones del menu, solo si se usan.
                valores: Preferencias.leer("aplicaciones.disenos", false) === true
                    ? Sonidos.tipos.concat([{ clave: "aplicaciones.disenoVolumen", texto: "Canciones", icono: "󰎈" }]) : Sonidos.tipos
                RenglonBarra {
                    required property var modelData
                    icono: apagado ? "󰖁" : modelData.icono
                    apagado: Sonidos.mudos.includes(modelData.clave)
                    ayuda: apagado ? "Activar" : "Silenciar"
                    texto: modelData.texto
                    predeterminado: 0.4
                    valor: Sonidos.cuanto(modelData.clave)
                    onMovido: v => Sonidos.poner(modelData.clave, v)
                    onAlternado: Sonidos.silenciar(modelData.clave, !apagado)
                }
            }
        }
    }
}
