import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Lo que el portapapeles pone en los ajustes (Super+O). Los limites los hace cumplir guardar.sh,
// que lee ajustes.json en cada copia.
Scope {
    id: ajustes

    property var datos

    Component.onCompleted: Secciones.registrar("portapapeles", 40, bloque, "escritorio", "Portapapeles", "󰅌")
    Component.onDestruction: Secciones.quitar("portapapeles")

    function leer(clave, fabrica) { return Preferencias.leer("portapapeles." + clave, fabrica); }
    function poner(clave, v, fabrica) { Preferencias.poner("portapapeles." + clave, v === fabrica ? undefined : v); }

    component Lista: Selector {
        Layout.fillWidth: true
        Layout.bottomMargin: empuje
        listaRecta: true
    }

    Component {
        id: bloque
        Bloque {
            // Al abrir: se aplican los limites para que la cuenta sea la real.
            Component.onCompleted: ajustes.datos.purgar()
            Apartado {
                titulo: "Portapapeles"
                icono: "󰅌"
                AjusteInterruptor {
                    etiqueta: "Guardar lo que copias"
                    detalle: "Las contraseñas de un gestor nunca se guardan"
                    palabras: "pausar historial clipboard history"
                    predeterminado: true
                    activo: ajustes.leer("pausado", false) !== true
                    onCambiado: v => ajustes.poner("pausado", !v, false)
                }
                Lista {
                    etiqueta: "Cuántas cosas guardar"
                    palabras: "máximo límite clipboard size"
                    predeterminado: 150
                    opciones: [{ valor: 25, texto: "25" }, { valor: 50, texto: "50" }, { valor: 150, texto: "150" }, { valor: 300, texto: "300" }, { valor: 500, texto: "500" }]
                    valor: ajustes.leer("maximo", 150)
                    onElegido: v => ajustes.poner("maximo", v, 150)
                }
                Lista {
                    etiqueta: "Cuánto tiempo guardar"
                    palabras: "días caducar borrar clipboard expire"
                    predeterminado: 0
                    opciones: [{ valor: 0, texto: "Sin límite" }, { valor: 1, texto: "1 día" }, { valor: 7, texto: "7 días" }, { valor: 30, texto: "30 días" }, { valor: 90, texto: "90 días" }]
                    valor: ajustes.leer("dias", 0)
                    onElegido: v => ajustes.poner("dias", v, 0)
                }
                AjusteInterruptor {
                    etiqueta: "Guardar imágenes"
                    palabras: "capturas fotos clipboard images"
                    predeterminado: true
                    activo: ajustes.leer("imagenes", true) !== false
                    onCambiado: v => ajustes.poner("imagenes", v, true)
                }
                Lista {
                    property bool disponible: ajustes.leer("imagenes", true) !== false
                    etiqueta: "Tamaño máximo de imagen"
                    palabras: "peso megas clipboard image size"
                    predeterminado: 0
                    opciones: [{ valor: 0, texto: "Sin límite" }, { valor: 1, texto: "1 MB" }, { valor: 5, texto: "5 MB" }, { valor: 10, texto: "10 MB" }, { valor: 25, texto: "25 MB" }]
                    valor: ajustes.leer("mb", 0)
                    onElegido: v => ajustes.poner("mb", v, 0)
                }
                AjusteInterruptor {
                    etiqueta: "Empezar vacío al encender"
                    detalle: "Borra lo que no esté fijado y sea de antes de encender"
                    palabras: "vaciar al apagar reiniciar clipboard clear on boot"
                    predeterminado: false
                    activo: ajustes.leer("alEncender", false) === true
                    onCambiado: v => ajustes.poner("alEncender", v, false)
                }
                AjusteInterruptor {
                    etiqueta: "Vaciar al bloquear"
                    detalle: "Borra lo que no esté fijado y lo último que copiaste"
                    palabras: "bloqueo privacidad clipboard clear on lock"
                    predeterminado: false
                    activo: ajustes.leer("alBloquear", false) === true
                    onCambiado: v => ajustes.poner("alBloquear", v, false)
                }
                AjusteSombra { clave: "portapapeles.sombra" }
                AjusteInterruptor {
                    etiqueta: "Difuminar lo de atrás"
                    palabras: "borroso desenfoque fondo ventanas blur"
                    predeterminado: true
                    activo: Preferencias.leer("portapapeles.difuminado", true) === true
                    onCambiado: v => Preferencias.poner("portapapeles.difuminado", v ? undefined : false)
                }
                AjusteBoton {
                    readonly property int van: ajustes.datos.cosas.filter(c => !ajustes.datos.fijas.includes(c.clave)).length
                    etiqueta: "Vaciar el historial"
                    detalle: van === 0 ? "No hay nada sin fijar" : "Sin fijar: " + van + ". Lo fijado se queda"
                    palabras: "borrar limpiar clipboard clear"
                    texto: "Vaciar"
                    confirmar: true
                    habilitado: van > 0
                    onPulsado: ajustes.datos.limpiar()
                }
            }
        }
    }
}
