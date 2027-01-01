import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.nucleo

// Ventanita de energia: la bateria en grande, el modo de energia, el brillo de cada monitor y el modo juego.
Cajon {
    id: panel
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

    Aparece {
        mostrar: panel.pila !== null
        TarjetaEstado {
            icono: Tema.pila(panel.total?.percentage ?? 0, !UPower.onBattery)
            tono: UPower.onBattery && (panel.total?.percentage ?? 1) <= 0.2 ? "#d93a5c" : "#7a55ee"
            titulo: Math.round((panel.total?.percentage ?? 0) * 100) + " %"
            detalle: [panel.estado, panel.resto].filter(t => t !== "").join(" · ")
        }
    }
    Aparece {
        mostrar: panel.pila !== null
        Franja {
            Layout.fillWidth: true
            opciones: [
                { valor: PowerProfile.PowerSaver, icono: "󰌪", texto: "Ahorro", ayuda: "Menos potencia, más batería" },
                { valor: PowerProfile.Balanced, icono: "󰗑", texto: "Normal", ayuda: "Equilibrado: para el uso de diario" },
                { valor: PowerProfile.Performance, icono: "󰓅", texto: "Máximo", ayuda: "Rendimiento: toda la potencia, más calor" }
            ].filter(m => m.valor !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
            valor: PowerProfiles.profile
            onElegido: v => PowerProfiles.profile = v
        }
    }
    Luz {}
    Cuadricula {
        Baldosa {
            icono: "󰊴"
            titulo: "Modo juego"
            prendido: Juego.activo
            detalle: !prendido ? "Apagado" : Juego.hayJuego && Juego.app ? Juego.app : "Prendido a mano"
            ayuda: "Calla los avisos y quita efectos. Elige qué hace en Super+O"
            onAlternado: Juego.alternar()
        }
        Baldosa {
            visible: panel.pila?.healthSupported ?? false
            enabled: false
            opacity: 1
            icono: "󰗶"
            titulo: "Salud " + Math.round(panel.pila?.healthPercentage ?? 0) + " %"
            detalle: "De la batería"
        }
    }
}
