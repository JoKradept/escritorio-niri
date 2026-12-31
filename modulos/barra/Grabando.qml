import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Ventanita de captura mientras se graba o se comparte la pantalla: apagar la pastilla lo detiene, y abajo
// se puede tomar una captura sin cortarlo. Al elegir se avisa con `cerrar`: la ventanita y la barra se van
// antes de que salga el selector de niri (el modulo grabar espera), asi no se estorban ni salen en la foto.
Cajon {
    id: panel

    property var niri
    signal cerrar

    readonly property var graba: Paneles.grabando
    function capturar(que) { cerrar(); Paneles.llamar("grabar", "tomar", que); }
    function que(t) {
        if (t?.Output) return "Pantalla " + t.Output.name;
        const v = t?.Window ? niri.ventanas.find(w => w.id === t.Window.id) : null;
        return v ? v.title || v.app_id || "Ventana" : "Ventana";
    }

    property real ahora: Date.now()
    Timer { running: panel.graba !== null; interval: 1000; repeat: true; onTriggered: panel.ahora = Date.now() }

    Rubro {
        visible: panel.graba !== null
        titulo: "Grabando"
        interruptor: true
        prendido: true
        verbos: ["Detener y guardar", "", ""]
        onAlternado: Paneles.llamar("grabar", "detener")
        Renglon {
            readonly property int s: Math.max(0, Math.floor((panel.graba?.pausado || panel.ahora / 1000) - (panel.graba?.desde ?? 0) - (panel.graba?.perdido ?? 0)))
            readonly property string cual: panel.graba?.que ?? ""
            pulsable: false
            icono: "󰑊"
            texto: (panel.graba?.desde ?? 0) > 0 ? Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") : "Preparando…"
            detalle: panel.graba?.pausado ? "En pausa" : cual.startsWith("pantalla:") ? "Pantalla " + cual.slice(9) : cual === "ventana" ? "Una ventana" : "Una sección"
            elegida: true
            tono: Tema.rojo
        }
    }
    Rubro {
        visible: panel.niri.compartiendo
        titulo: "Compartiendo"
        interruptor: true
        prendido: true
        confirmar: true
        pregunta: "¿Dejar de compartir?"
        verbos: ["Dejar de compartir", "", ""]
        onAlternado: new Set(panel.niri.casts.map(c => c.session_id)).forEach(s => panel.niri.accion("stop-cast", "--session-id", String(s)))
        Repeater {
            model: panel.niri.casts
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
    }
    Rubro {
        titulo: "Capturar"
        Repeater {
            model: Quickshell.screens
            Renglon {
                required property var modelData
                icono: "󰍹"
                texto: "Pantalla " + modelData.name
                onPulsada: panel.capturar("pantalla:" + modelData.name)
            }
        }
        Renglon { icono: "󰖯"; texto: "Ventana"; detalle: "Haz clic en la que quieras"; onPulsada: panel.capturar("ventana") }
        Renglon { icono: "󰆞"; texto: "Sección"; detalle: "Arrastra para marcarla y dibuja encima"; onPulsada: panel.capturar("seccion") }
        BotonCajon {
            visible: panel.graba === null
            Layout.fillWidth: true
            texto: "Grabar video…"
            onPulsado: { panel.cerrar(); Paneles.llamar("grabar", "alternar"); }
        }
    }
}
