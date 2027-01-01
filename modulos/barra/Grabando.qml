import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Ventanita de captura mientras se graba o se comparte la pantalla: la baldosa roja lo detiene, y abajo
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

    Aparece {
        mostrar: panel.graba !== null
        TarjetaEstado {
            readonly property int s: Math.max(0, Math.floor((panel.graba?.pausado || panel.ahora / 1000) - (panel.graba?.desde ?? 0) - (panel.graba?.perdido ?? 0)))
            readonly property string cual: panel.graba?.que ?? ""
            icono: "󰑊"
            tono: "#d93a5c"
            titulo: (panel.graba?.desde ?? 0) > 0 ? Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") : "Preparando…"
            detalle: panel.graba?.pausado ? "En pausa" : "Grabando " + (cual.startsWith("pantalla:") ? "la pantalla " + cual.slice(9) : cual === "ventana" ? "una ventana" : "una sección")
        }
    }
    Aparece {
        mostrar: panel.graba !== null
        Baldosa {
            icono: "󰓛"
            titulo: "Detener y guardar"
            detalle: ""
            prendido: true
            tono: "#b82e4b"
            onAlternado: Paneles.llamar("grabar", "detener")
        }
    }
    Rubro {
        mostrar: panel.niri.compartiendo
        titulo: "Compartiendo"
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
        Baldosa {
            icono: "󰓛"
            titulo: "Dejar de compartir"
            detalle: ""
            prendido: true
            tono: "#b82e4b"
            confirmar: true
            pregunta: "¿Dejar de compartir?"
            onAlternado: new Set(panel.niri.casts.map(c => c.session_id)).forEach(s => panel.niri.accion("stop-cast", "--session-id", String(s)))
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
        Aparece {
            mostrar: panel.graba === null
            BotonCajon {
                Layout.fillWidth: true
                texto: "Grabar video…"
                onPulsado: { panel.cerrar(); Paneles.llamar("grabar", "alternar"); }
            }
        }
    }
}
