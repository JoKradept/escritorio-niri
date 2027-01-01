import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Ventanita de captura. Mientras se graba o se comparte la pantalla, el boton rojo lo detiene, y abajo
// se puede tomar una captura sin cortarlo. Al elegir se avisa con `cerrar`: la ventanita y la barra se van
// antes de que salga el selector de niri (el modulo grabar espera), asi no se estorban ni salen en la foto.
Cajon {
    id: panel
    seccion: "grabar"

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
        BotonCajon { Layout.fillWidth: true; tono: Tema.rojo; texto: "Detener y guardar"; onPulsado: Paneles.llamar("grabar", "detener") }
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
