import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Lo que el menu de aplicaciones pone en los ajustes (Super+O). Orden, grupos y tarjeta se guardan donde
// siempre (aplicaciones.json, por Datos); lo demas, en ajustes.json.
Scope {
    id: ajustes

    property var datos

    Component.onCompleted: Secciones.registrar("aplicaciones", 30, bloque, "escritorio", "Menú de aplicaciones", "󰀻")
    Component.onDestruction: Secciones.quitar("aplicaciones")

    function poner(clave, v, fabrica) { Preferencias.poner("aplicaciones." + clave, v === fabrica ? undefined : v); }

    component Lista: Selector {
        Layout.fillWidth: true
        Layout.bottomMargin: empuje
        listaRecta: true
    }

    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Menú de aplicaciones"
                icono: "󰀻"
                Lista {
                    etiqueta: "Orden"
                    palabras: "apps programas launcher sort"
                    predeterminado: "usos"
                    opciones: [{ valor: "usos", texto: "Más usadas" }, { valor: "reciente", texto: "Recientes" }, { valor: "nombre", texto: "Nombre" }]
                    valor: ajustes.datos.guardado.orden
                    onElegido: v => ajustes.datos.guardar({ orden: v })
                }
                Lista {
                    etiqueta: "Grupos"
                    palabras: "agrupar categorías apps group"
                    predeterminado: "categoria"
                    opciones: [{ valor: "no", texto: "Sin agrupar" }, { valor: "categoria", texto: "Por categoría" }, { valor: "letra", texto: "Por letra" }]
                    valor: ajustes.datos.guardado.agrupar
                    onElegido: v => ajustes.datos.guardar({ agrupar: v })
                }
                Lista {
                    etiqueta: "Tarjeta de arriba"
                    palabras: "ficha equipo gráficas apps card"
                    predeterminado: "app"
                    opciones: [{ valor: "app", texto: "La aplicación elegida" }, { valor: "equipo", texto: "Gráficas del equipo" }]
                    valor: ajustes.datos.guardado.arriba ?? "app"
                    onElegido: v => ajustes.datos.guardar({ arriba: v })
                }
                AjusteInterruptor {
                    etiqueta: "Mostrar apps ocultas"
                    palabras: "escondidas hidden nodisplay launcher"
                    predeterminado: false
                    activo: Preferencias.leer("aplicaciones.ocultas", false) === true
                    onCambiado: v => ajustes.poner("ocultas", v, false)
                }
                AjusteInterruptor {
                    etiqueta: "Lista de procesos"
                    detalle: "La pestaña Procesos del menú"
                    palabras: "apps tareas cpu memoria task manager"
                    predeterminado: true
                    activo: Preferencias.leer("aplicaciones.procesos", true) !== false
                    onCambiado: v => ajustes.poner("procesos", v, true)
                }
                AjusteBoton {
                    readonly property int total: ajustes.datos.totalUsos
                    etiqueta: "Conteo de usos"
                    detalle: total === 1 ? "1 apertura contada" : total + " aperturas contadas"
                    palabras: "borrar olvidar historial apps reset usage"
                    texto: "Borrar"
                    confirmar: true
                    habilitado: total > 0
                    onPulsado: ajustes.datos.guardar({ usos: {}, ultimos: {}, acciones: {} })
                }
            }
        }
    }
}
