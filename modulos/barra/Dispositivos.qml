import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.nucleo

// Seccion de Bluetooth (va en Internet): lo conectado a la vista; los demas aparatos y la busqueda, recogidos.
Rubro {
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
    property string fallo: ""               // direccion del ultimo que no se pudo emparejar

    titulo: "Bluetooth"
    interruptor: panel.adaptador !== null
    prendido: adaptador?.enabled ?? false
    readonly property var unidos: panel.mios.filter(a => a.connected)
    confirmar: prendido && unidos.length > 0
    pregunta: unidos.length === 1 ? "¿Desconectar " + unidos[0].name + "?" : "¿Desconectar " + unidos.length + " aparatos?"
    onAlternado: panel.adaptador.enabled = !panel.prendido
    Renglon {
        visible: panel.prendido
        icono: "󰈈"
        texto: "Visible"
        detalle: panel.adaptador?.discoverable ? "Te ven como «" + panel.adaptador.name + "»"
               : (panel.adaptador?.discoverableTimeout ?? 0) > 0 ? "Que otros me encuentren, " + Math.round(panel.adaptador.discoverableTimeout / 60) + " min"
               : "Que otros me encuentren"
        interruptor: true
        elegida: panel.adaptador?.discoverable ?? false
        enabled: panel.prendido
        onPulsada: {
            const si = !panel.adaptador.discoverable;
            if (si) panel.adaptador.pairable = true;    // visible sin esto: lo ven, pero rechaza a todos
            panel.adaptador.discoverable = si;
        }
    }
    Letra {
        visible: panel.adaptador === null
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: "¿Está activo el servicio? sudo systemctl enable --now bluetooth"
        osu: 13
        tono: Tema.panel.textoTenue
    }

    Component {
        id: aparato
        Renglon {
            required property var modelData
            icono: panel.iconoDe(modelData)
            texto: modelData.name || modelData.address
            detalle: modelData.connected ? "Conectado" + (modelData.batteryAvailable ? " · batería " + Math.round(modelData.battery * 100) + " %" : "")
                   : modelData.state === BluetoothDeviceState.Connecting ? "Conectando…"
                   : modelData.pairing ? "Emparejando…" : "Clic para conectar"
            elegida: modelData.connected
            onPulsada: panel.accion(modelData)
        }
    }
    Repeater { model: panel.unidos; delegate: aparato }
    Rubro {
        anidado: true
        id: otrosAparatos
        readonly property var otros: panel.mios.filter(a => !a.connected)
        visible: otros.length > 0
        titulo: panel.unidos.length > 0 ? "Otros aparatos" : "Mis aparatos"
        recogido: panel.unidos.length > 0      // sin nada conectado, es lo que se viene a buscar
        cuenta: otros.length
        Repeater { model: otrosAparatos.otros; delegate: aparato }
    }

    Rubro {
        anidado: true
        titulo: "Buscar nuevos"
        cuenta: prendido ? panel.nuevos.length : -1
        interruptor: true
        prendido: (panel.adaptador?.discovering ?? false) || panel.nuevos.some(a => a.pairing)
        verbos: ["Detener", "Buscar", ""]
        onAlternado: panel.adaptador.discovering = !prendido
        Letra { visible: panel.nuevos.length === 0; text: "Buscando aparatos…"; osu: 14; tono: Tema.panel.textoTenue }
        Repeater {
            model: panel.nuevos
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
