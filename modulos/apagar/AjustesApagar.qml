import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo

// Que sale en el menu de apagar. Se elige en los ajustes (Super+O).
Scope {
    id: ajustes
    required property var menu

    Component.onCompleted: Secciones.registrar("apagar", 15, bloque, "sistema", "Menú de apagar", "󰐥")
    Component.onDestruction: Secciones.quitar("apagar")

    Component {
        id: bloque
        Bloque {
            id: b
            property bool hiberna: false
            Process {
                running: true
                command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]
                stdout: StdioCollector { onStreamFinished: b.hiberna = /yes|challenge/.test(text) }
            }
            Apartado {
                titulo: "Menú de apagar"
                icono: "󰐥"
                AjusteNota { text: "Qué botones salen. Apagar siempre está." }
                Repeater {
                    model: ajustes.menu.todas.filter(a => a.clave !== "apagar")
                    AjusteInterruptor {
                        required property var modelData
                        property bool disponible: modelData.clave !== "hibernar" || b.hiberna
                        etiqueta: modelData.texto
                        palabras: "boton power menu " + ({ salir: "logout", bloquear: "lock", suspender: "sleep suspend", hibernar: "hibernate", reiniciar: "reboot restart" })[modelData.clave]
                        predeterminado: modelData.defecto ?? true
                        activo: ajustes.menu.sale(modelData)
                        onCambiado: v => Preferencias.poner("apagar." + modelData.clave, v === predeterminado ? undefined : v)
                    }
                }
                AjusteSombra { clave: "apagar.sombra" }
                AjusteInterruptor {
                    etiqueta: "Pedir confirmación"
                    detalle: "Un segundo clic antes de cerrar sesión, reiniciar o apagar."
                    palabras: "confirmar seguro confirm"
                    predeterminado: true
                    activo: ajustes.menu.confirma
                    onCambiado: v => Preferencias.poner("apagar.confirmar", v ? undefined : false)
                }
            }
        }
    }
}
