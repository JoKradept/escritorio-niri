import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Ventanita de USB: un rubro por memoria con sus particiones; su pastilla la monta o la expulsa. Clic en una
// particion: la monta, o si ya esta montada la abre (en yazi).
Cajon {
    id: panel

    property var con

    Rubro {
        visible: panel.con.memorias.length === 0
        titulo: "USB"
        cuenta: 0
        Letra { text: "No hay memorias conectadas."; osu: 14; tono: Tema.panel.textoTenue }
    }
    Repeater {
        model: panel.con.memorias
        Rubro {
            id: memoria
            required property var modelData
            titulo: modelData.nombre
            // Prendida: montada. Apagarla la expulsa.
            interruptor: true
            prendido: modelData.particiones.some(p => p.montada)
            verbos: ["Expulsar", "Montar", modelData.tam + " · sin montar"]
            readonly property bool suya: panel.con.usbDe === modelData.ruta
            ocupado: suya && panel.con.usbOcupada
            falla: suya ? panel.con.errorUsb : ""
            confirmar: prendido
            pregunta: "¿Expulsar?"
            onAlternado: if (prendido) panel.con.expulsar(modelData); else panel.con.montar(modelData, modelData.particiones)
            Repeater {
                model: memoria.modelData.particiones
                Renglon {
                    required property var modelData
                    icono: modelData.montada ? "󰉋" : "󰋊"
                    texto: modelData.nombre + " · " + modelData.tam
                    detalle: modelData.montada ? (modelData.libre ? modelData.libre + " libres" : modelData.montada) + " · clic para abrir" : "Sin montar · clic para montar"
                    elegida: modelData.montada !== ""
                    onPulsada: modelData.montada ? panel.con.abrir(modelData.montada) : panel.con.montar(memoria.modelData, [modelData])
                }
            }
        }
    }
}
