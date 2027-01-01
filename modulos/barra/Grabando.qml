import QtQuick
import QtQuick.Layouts
import qs.nucleo

// En la ventanita de la canasta: lo que se esta grabando o compartiendo, y como detenerlo.
Aparece {
    id: panel

    property var niri
    mostrar: graba !== null || niri.compartiendo
    readonly property var graba: Paneles.grabando
    function que(t) {
        if (t?.Output) return "Pantalla " + t.Output.name;
        const v = t?.Window ? niri.ventanas.find(w => w.id === t.Window.id) : null;
        return v ? v.title || v.app_id || "Ventana" : "Ventana";
    }

    property real ahora: Date.now()
    Timer { running: panel.graba !== null; interval: 1000; repeat: true; onTriggered: panel.ahora = Date.now() }

    Rubro {
        mostrar: panel.graba !== null
        titulo: panel.graba?.pausado ? "En pausa" : "Grabando"
        plegable: false
        Renglon {
            readonly property int s: Math.max(0, Math.floor((panel.graba?.pausado || panel.ahora / 1000) - (panel.graba?.desde ?? 0) - (panel.graba?.perdido ?? 0)))
            readonly property string cual: panel.graba?.que ?? ""
            pulsable: false
            icono: "󰑊"
            elegida: true
            tono: Tema.rojo
            texto: (panel.graba?.desde ?? 0) > 0 ? Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") : "Preparando…"
            detalle: cual.startsWith("pantalla:") ? "La pantalla " + cual.slice(9) : cual === "ventana" ? "Una ventana" : "Una sección"
        }
    }
    Rubro {
        mostrar: panel.niri.compartiendo
        titulo: "Compartiendo"
        plegable: false
        Vivos {
            clave: c => panel.niri.clave(c)
            valores: panel.niri.casts
            Renglon {
                required property var modelData
                pulsable: false
                icono: "󰄘"
                texto: panel.que(modelData.target)
                detalle: modelData.is_active ? "Se está viendo" : "En pausa"
                elegida: true
                tono: Tema.rojo
            }
        }
        Renglon {
            icono: "󰓛"
            texto: "Dejar de compartir"
            confirmar: true
            pregunta: "Otro clic para dejar de compartir"
            onPulsada: new Set(panel.niri.casts.map(c => c.session_id)).forEach(s => panel.niri.accion("stop-cast", "--session-id", String(s)))
        }
    }
}
