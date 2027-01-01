import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// El telefono en los ajustes (Super+O): emparejar y desemparejar.
Scope {
    id: ajustes
    property var tel

    Component.onCompleted: Secciones.registrar("telefono", 20, bloque, "red", "Teléfono", "󰄜")
    Component.onDestruction: Secciones.quitar("telefono")

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: ajustes.tel.pedir("mirar")
            Apartado {
                titulo: "Teléfono"
                icono: "󰄜"
                AjusteNota {
                    text: !ajustes.tel.hay ? "Falta instalar KDE Connect en la laptop: sudo pacman -S kdeconnect sshfs scrcpy"
                        : ajustes.tel.aparatos.length === 0 ? "No se ve ningún teléfono. Instala KDE Connect en él, ábrelo en la misma red y permítelo en la sección Firewall."
                        : "Al emparejar, compara el código en los dos."
                }
                Repeater {
                    model: ScriptModel { values: ajustes.tel.aparatos; objectProp: "id" }
                    AjusteBoton {
                        required property var modelData
                        readonly property var a: modelData
                        etiqueta: a.nombre
                        detalle: a.pide ? "Quiere emparejarse. Código: " + a.clave : a.espera ? "Acéptalo en el teléfono. Código: " + a.clave
                               : a.emparejado ? (a.alcance ? "Emparejado y conectado" : "Emparejado, sin conexión") : "Sin emparejar"
                        palabras: "phone kde connect celular móvil emparejar pair android"
                        texto: a.pide ? "Aceptar" : a.espera ? "Cancelar" : a.emparejado ? "Desemparejar" : "Emparejar"
                        textoAntes: a.pide ? "Rechazar" : ""
                        confirmar: a.emparejado
                        onPulsado: ajustes.tel.pedir(a.pide ? "aceptar" : a.espera ? "cancelar" : a.emparejado ? "desemparejar" : "emparejar", {}, a.id)
                        onAntes: ajustes.tel.pedir("cancelar", {}, a.id)
                    }
                }
                AjusteNota { text: ajustes.tel.error; visible: text !== ""; alerta: true }
            }
        }
    }
}
