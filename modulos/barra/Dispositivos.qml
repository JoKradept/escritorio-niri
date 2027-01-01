import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.nucleo

// Ventanita de Bluetooth: prenderlo y hacerse visible; tus aparatos (un clic conecta o desconecta) y los nuevos, al
// buscarlos. Como internet, no sale en lo que se graba o comparte.
Cajon {
    id: panel
    seccion: "red"

    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property var todos: adaptador ? [...adaptador.devices.values] : []
    readonly property var mios: todos.filter(a => a.paired || a.connected)
        .sort((a, b) => (b.connected - a.connected) || (a.name || "").localeCompare(b.name || ""))
    readonly property var nuevos: todos.filter(a => !a.paired && !a.connected && a.name)
        .sort((a, b) => (a.name || "").localeCompare(b.name || ""))
    function iconoDe(a) {
        const i = a.icon || "";
        return i.includes("audio-head") ? "󰋋" : i.includes("audio") ? "󰓃" : i.includes("phone") ? "󰏲"
             : i.includes("keyboard") ? "󰌌" : i.includes("mouse") ? "󰍽" : i.includes("gam") ? "󰊴" : "󰂯";
    }
    function accion(a) {
        if (a.connected) a.disconnect();
        else if (a.paired) a.connect();
        else {
            // Sin `pairable` los aparatos de bajo consumo no guardan las llaves. Las preguntas las hace
            // Emparejar, que tambien lo marca de confianza al terminar.
            fallo = "";
            adaptador.pairable = true;
            a.pair();
        }
    }
    readonly property bool prendido: adaptador?.enabled ?? false
    readonly property var unidos: mios.filter(a => a.connected)
    readonly property bool buscando: (adaptador?.discovering ?? false) || nuevos.some(a => a.pairing)
    function pila(a) { return a.batteryAvailable ? Math.round(a.battery * 100) + " % de batería" : ""; }
    property string fallo: ""               // direccion del ultimo que no se pudo emparejar

    Component {
        id: aparato
        Renglon {
            required property var modelData
            icono: panel.iconoDe(modelData)
            texto: modelData.name || modelData.address
            detalle: modelData.connected ? ["Conectado", panel.pila(modelData)].filter(t => t !== "").join(" · ")
                   : modelData.state === BluetoothDeviceState.Connecting ? "Conectando…"
                   : modelData.pairing ? "Emparejando…" : "Clic para conectar"
            elegida: modelData.connected
            onPulsada: panel.accion(modelData)
        }
    }
    Aparece { mostrar: panel.adaptador === null; NotaCajon { text: "Sin Bluetooth. ¿Está activo el servicio?\nsudo systemctl enable --now bluetooth" } }
    Rubro {
        mostrar: panel.adaptador !== null
        titulo: "Bluetooth"
        interruptor: true
        prendido: panel.prendido
        confirmar: prendido && panel.unidos.length > 0
        pregunta: panel.unidos.length === 1 ? "¿Desconectar 1 aparato?" : "¿Desconectar " + panel.unidos.length + "?"
        onAlternado: panel.adaptador.enabled = !prendido
        Renglon {
            readonly property int minutos: Math.round((panel.adaptador?.discoverableTimeout ?? 0) / 60)
            icono: "󰈈"
            texto: "Visible"
            detalle: elegida ? "Te ven como «" + panel.adaptador.name + "»" : "Que otros me encuentren" + (minutos > 0 ? ", " + minutos + " min" : "")
            interruptor: true
            elegida: panel.adaptador?.discoverable ?? false
            onPulsada: {
                const si = !elegida;
                if (si) panel.adaptador.pairable = true;    // visible sin esto: lo ven, pero rechaza a todos
                panel.adaptador.discoverable = si;
            }
        }
        Rubro {
            anidado: true
            mostrar: panel.mios.length > 0
            titulo: "Mis aparatos"
            cuenta: panel.mios.length
            Vivos { valores: panel.mios; clave: a => a.address; fila: aparato }
        }
        Rubro {
            anidado: true
            titulo: "Buscar nuevos"
            cuenta: prendido ? panel.nuevos.length : -1
            interruptor: true
            prendido: panel.buscando
            onAlternado: panel.adaptador.discovering = !prendido
            Aparece { mostrar: panel.nuevos.length === 0; NotaCajon { text: "Buscando… Pon tu aparato en modo de emparejar." } }
            Vivos {
                clave: a => a.address
                valores: panel.buscando ? panel.nuevos : []
                Renglon {
                    required property var modelData
                    icono: panel.iconoDe(modelData)
                    texto: modelData.name
                    detalle: modelData.pairing ? "Emparejando…" : panel.fallo === modelData.address ? "No se pudo. Clic para reintentar"
                           : "Clic para emparejar"
                    readonly property bool emparejando: modelData.pairing
                    onEmparejandoChanged: if (!emparejando && !modelData.paired) panel.fallo = modelData.address
                    elegida: modelData.pairing
                    tono: Tema.amarillo
                    onPulsada: if (!modelData.pairing) panel.accion(modelData)
                }
            }
        }
    }
}
