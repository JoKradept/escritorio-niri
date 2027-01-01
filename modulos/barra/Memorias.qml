import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Ventanita de USB: una seccion por memoria con sus particiones; prenderla la monta y apagarla la expulsa. Clic en una
// particion: la monta, o si ya esta montada la abre (en yazi).
Cajon {
    id: panel
    seccion: "almacenamiento"

    property var con

    Aparece { mostrar: panel.con.memorias.length === 0; NotaCajon { text: "No hay memorias USB conectadas." } }
    Vivos {
        clave: m => m.ruta
        valores: panel.con.memorias
        Rubro {
            id: memoria
            required property var modelData
            readonly property bool suya: panel.con.usbDe === modelData.ruta
            titulo: modelData.nombre + " · " + modelData.tam
            // Prendida: montada. Apagarla la expulsa.
            interruptor: true
            prendido: modelData.particiones.some(p => p.montada)
            ocupado: suya && panel.con.usbOcupada
            falla: suya ? panel.con.errorUsb : ""
            confirmar: prendido
            pregunta: "¿Expulsar?"
            onAlternado: if (prendido) panel.con.expulsar(modelData); else panel.con.montar(modelData, modelData.particiones)
            Vivos {
                clave: p => p.ruta
                valores: memoria.modelData.particiones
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
