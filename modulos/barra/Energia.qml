import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.nucleo

// Ventanita de energia: la bateria, el modo de energia, el brillo de cada monitor y el modo juego.
Cajon {
    id: panel
    seccion: "energia"
    readonly property var pila: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    readonly property var total: UPower.displayDevice

    function tiempo(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h > 0 ? h + " h " + m + " min" : m + " min"; }
    readonly property string estado: {
        const e = total?.state;
        return e === UPowerDeviceState.FullyCharged ? "Cargada" : e === UPowerDeviceState.Charging ? "Cargando"
             : UPower.onBattery ? "Usando la batería" : "Enchufada, sin cargar";
    }
    readonly property string resto: {
        if (!total) return "";
        const v = Math.abs(total.changeRate) > 0.05 ? Math.abs(total.changeRate).toFixed(1).replace(".", ",") + "\u00a0W" : "";
        const t = UPower.onBattery ? total.timeToEmpty > 0 ? "quedan " + tiempo(total.timeToEmpty) : ""
                                   : total.timeToFull > 0 ? "llena en " + tiempo(total.timeToFull) : "";
        return [t, v].filter(x => x !== "").join(" · ");
    }

    Rubro {
        mostrar: panel.pila !== null
        titulo: "Batería"
        Renglon {
            pulsable: false
            icono: Tema.pila(panel.total?.percentage ?? 0, !UPower.onBattery)
            texto: Math.round((panel.total?.percentage ?? 0) * 100) + " % · " + panel.estado
            detalle: panel.resto
            elegida: UPower.onBattery && (panel.total?.percentage ?? 1) <= 0.2
            tono: Tema.rojo
        }
        Renglon {
            visible: panel.pila?.healthSupported ?? false
            pulsable: false
            icono: "󰗶"
            texto: "Salud: " + Math.round(panel.pila?.healthPercentage ?? 0) + " %"
            detalle: "De lo que cargaba cuando era nueva"
        }
    }
    Rubro {
        mostrar: panel.pila !== null
        titulo: "Modo de energía"
        Repeater {
            model: [
                { v: PowerProfile.PowerSaver, i: "󰌪", t: "Ahorro", d: "Menos potencia, más batería" },
                { v: PowerProfile.Balanced, i: "󰗑", t: "Equilibrado", d: "Para el uso de diario" },
                { v: PowerProfile.Performance, i: "󰓅", t: "Rendimiento", d: "Toda la potencia, más calor" }
            ].filter(m => m.v !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
            Renglon {
                required property var modelData
                icono: modelData.i
                texto: modelData.t
                detalle: modelData.d
                elegida: PowerProfiles.profile === modelData.v
                onPulsada: PowerProfiles.profile = modelData.v
            }
        }
    }
    Luz {}
    Renglon {
        icono: "󰊴"
        texto: "Modo juego"
        detalle: !elegida ? "Calla los avisos y quita efectos" : Juego.hayJuego && Juego.app ? Juego.app : "Prendido a mano"
        ayuda: "Elige qué hace en Super+O"
        interruptor: true
        elegida: Juego.activo
        onPulsada: Juego.alternar()
    }
}
