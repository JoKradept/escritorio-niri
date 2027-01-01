import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.nucleo

// Ventanita de Bluetooth: lo conectado arriba; prenderlo y hacerse visible; tus aparatos (un clic conecta o
// desconecta) y los nuevos, al buscarlos. Como internet, no sale en lo que se graba o comparte.
Cajon {
    id: panel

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
    readonly property var otros: mios.filter(a => !a.connected)
    readonly property bool buscando: (adaptador?.discovering ?? false) || nuevos.some(a => a.pairing)
    function pila(a) { return a.batteryAvailable ? Math.round(a.battery * 100) + " % de batería" : ""; }
    property string fallo: ""               // direccion del ultimo que no se pudo emparejar

    TarjetaEstado {
        readonly property var uno: panel.unidos[0] ?? null
        icono: !panel.prendido ? "󰂲" : uno ? panel.iconoDe(uno) : "󰂯"
        viva: panel.prendido
        titulo: panel.adaptador === null ? "Sin Bluetooth" : !panel.prendido ? "Apagado" : uno ? uno.name || uno.address : "Nada conectado"
        detalle: panel.adaptador === null ? "¿Está activo el servicio? sudo systemctl enable --now bluetooth"
               : !panel.prendido ? "Préndelo para usar tus aparatos"
               : !uno ? "Elige uno de tus aparatos o busca uno nuevo"
               : panel.unidos.length > 1 ? "y " + (panel.unidos.length - 1) + " más" : panel.pila(uno) || "Conectado"
    }
    Aparece {
        mostrar: panel.adaptador !== null
        Cuadricula {
            Baldosa {
                icono: "󰂯"
                titulo: "Bluetooth"
                prendido: panel.prendido
                confirmar: prendido && panel.unidos.length > 0
                pregunta: panel.unidos.length === 1 ? "¿Desconectar 1 aparato?" : "¿Desconectar " + panel.unidos.length + "?"
                onAlternado: panel.adaptador.enabled = !prendido
            }
            Baldosa {
                enabled: panel.prendido
                icono: "󰈈"
                titulo: "Visible"
                prendido: panel.adaptador?.discoverable ?? false
                readonly property int minutos: Math.round((panel.adaptador?.discoverableTimeout ?? 0) / 60)
                detalle: !prendido ? "No te encuentran" : minutos > 0 ? "Por " + minutos + " min" : "Te encuentran"
                ayuda: "Que otros aparatos te encuentren como «" + (panel.adaptador?.name ?? "") + "»"
                onAlternado: {
                    const si = !prendido;
                    if (si) panel.adaptador.pairable = true;    // visible sin esto: lo ven, pero rechaza a todos
                    panel.adaptador.discoverable = si;
                }
            }
        }
    }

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
    Rubro {
        mostrar: panel.prendido && panel.mios.length > 0
        titulo: "Mis aparatos"
        Vivos { valores: panel.mios; clave: a => a.address; fila: aparato }
    }
    Rubro {
        mostrar: panel.prendido
        titulo: "Nuevos"
        acciones: [{ texto: panel.buscando ? "Detener" : "Buscar", hacer: () => panel.adaptador.discovering = !panel.buscando }]
        Aparece { mostrar: panel.nuevos.length === 0 || !panel.buscando; NotaCajon { text: panel.buscando ? "Buscando aparatos…" : "Pon tu aparato en modo de emparejar y pulsa Buscar." } }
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
