import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Ventanita de USB: por memoria, una baldosa que la monta o la expulsa y sus particiones. Clic en una particion:
// la monta, o si ya esta montada la abre (en yazi).
Cajon {
    id: panel

    property var con

    Aparece { mostrar: panel.con.memorias.length === 0; NotaCajon { text: "No hay memorias conectadas." } }
    Vivos {
        clave: m => m.ruta
        valores: panel.con.memorias
        ColumnLayout {
            id: memoria
            required property var modelData
            Layout.fillWidth: true
            spacing: 4
            Baldosa {
                readonly property bool suya: panel.con.usbDe === memoria.modelData.ruta
                icono: "󰕓"
                titulo: memoria.modelData.nombre
                prendido: memoria.modelData.particiones.some(p => p.montada)
                detalle: memoria.modelData.tam + (prendido ? " · clic para expulsarla" : " · clic para montarla")
                ocupado: suya && panel.con.usbOcupada
                falla: suya ? panel.con.errorUsb : ""
                confirmar: prendido
                pregunta: "¿Expulsar?"
                onAlternado: if (prendido) panel.con.expulsar(memoria.modelData); else panel.con.montar(memoria.modelData, memoria.modelData.particiones)
            }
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
