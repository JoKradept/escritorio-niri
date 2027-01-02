import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// El panel de la hora en los ajustes (Super+O).
Scope {
    id: ajustes
    property var clima

    Component.onCompleted: Secciones.registrar("hora", 15, bloque, "escritorio", "Panel de la hora", "󰃭")
    Component.onDestruction: Secciones.quitar("hora")

    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Panel de la hora"
                icono: "󰃭"
                AjusteInterruptor {
                    etiqueta: "Clima"
                    detalle: "Le manda a Open-Meteo las coordenadas de tu ciudad."
                    palabras: "tiempo pronóstico temperatura lluvia weather"
                    predeterminado: true
                    activo: ajustes.clima.quiere
                    onCambiado: v => Preferencias.poner("hora.clima", v ? undefined : false)
                }
                AjusteTexto {
                    visible: ajustes.clima.quiere
                    etiqueta: "Ciudad"
                    palabras: "clima lugar ubicación weather city location"
                    pista: "Escribe tu ciudad y Enter"
                    valor: ajustes.clima.ciudad?.n ?? ""
                    onCambiado: v => { if (v === "") Preferencias.poner("hora.ciudad", undefined); else ajustes.clima.buscar(v); }
                }
                AjusteNota { visible: ajustes.clima.quiere && text !== ""; text: ajustes.clima.nota }
                Repeater {
                    model: ajustes.clima.halladas
                    AjusteBoton {
                        required property var modelData
                        etiqueta: modelData.n
                        detalle: modelData.d
                        texto: "Elegir"
                        onPulsado: ajustes.clima.elegir(modelData)
                    }
                }
                AjusteInterruptor {
                    etiqueta: "La semana empieza en lunes"
                    palabras: "calendario domingo calendar week monday sunday"
                    predeterminado: true
                    activo: Preferencias.leer("hora.lunes", true) === true
                    onCambiado: v => Preferencias.poner("hora.lunes", v ? undefined : false)
                }
                AjusteInterruptor {
                    etiqueta: "Temporizador en la barra"
                    detalle: "Cuánto falta, mientras corre."
                    palabras: "timer cuenta atrás cronómetro"
                    predeterminado: true
                    activo: Preferencias.leer("hora.enBarra", true) === true
                    onCambiado: v => Preferencias.poner("hora.enBarra", v ? undefined : false)
                }
                AjusteSombra { clave: "hora.sombra" }
            }
        }
    }
}
