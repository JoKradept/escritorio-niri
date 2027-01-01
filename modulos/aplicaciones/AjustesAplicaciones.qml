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

    readonly property var categorias: datos.categoriasDe(Preferencias.leer("aplicaciones.ocultas", false) === true).map(c => c.v)
    function mover(nombre, n) {
        const l = [...categorias], i = l.indexOf(nombre);
        if (i + n < 0 || i + n >= l.length) return;
        l.splice(i + n, 0, l.splice(i, 1)[0]);
        Preferencias.poner("aplicaciones.ordenCategorias", l);
    }
    function fijar(nombre, si) {
        const l = datos.fijas.filter(c => c !== nombre).concat(si ? [nombre] : []);
        Preferencias.poner("aplicaciones.fijas", l.length ? l : undefined);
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
                AjusteSombra { clave: "aplicaciones.sombra" }
                AjusteInterruptor {
                    etiqueta: "Difuminar lo de atrás"
                    palabras: "borroso desenfoque fondo ventanas blur"
                    predeterminado: true
                    activo: Preferencias.leer("aplicaciones.difuminado", true) === true
                    onCambiado: v => Preferencias.poner("aplicaciones.difuminado", v ? undefined : false)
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
            Apartado {
                parte: true
                titulo: "Fondos y música"
                icono: "󰸉"
                AjusteInterruptor {
                    etiqueta: "Usar perfiles"
                    detalle: "Fondos y canción al elegir una aplicación en el menú"
                    palabras: "imagen gif canción música fondo cambiante tema theme background song"
                    predeterminado: false
                    activo: ajustes.datos.conDisenos
                    onCambiado: v => ajustes.poner("disenos", v, false)
                }
                Ajuste {
                    property bool disponible: ajustes.datos.conDisenos
                    Layout.fillWidth: true
                    etiqueta: "Turno"
                    palabras: "diseño por aplicación cambiar de fondo segundos cambiante slideshow"
                    minimo: 3
                    maximo: 60
                    paso: 1
                    predeterminado: 10
                    valor: Preferencias.leer("aplicaciones.disenoCada", 10)
                    textoValor: "cada " + valor + " s"
                    onMovido: v => ajustes.poner("disenoCada", Math.round(v), 10)
                }
                Ajuste {
                    property bool disponible: ajustes.datos.conDisenos
                    Layout.fillWidth: true
                    etiqueta: "Desenfocar"
                    palabras: "diseño por aplicación difuminar difuminación borroso fondos blur"
                    minimo: 0
                    maximo: 100
                    paso: 5
                    predeterminado: 0
                    valor: Preferencias.leer("aplicaciones.disenoDesenfoque", 0) * 100
                    textoValor: valor === 0 ? "nada" : Math.round(valor) + "%"
                    onMovido: v => ajustes.poner("disenoDesenfoque", Math.round(v) / 100, 0)
                }
                Ajuste {
                    property bool disponible: ajustes.datos.conDisenos
                    Layout.fillWidth: true
                    etiqueta: "Volumen"
                    palabras: "diseño por aplicación canción música volume"
                    minimo: 0
                    maximo: 100
                    paso: 5
                    predeterminado: Math.round(Sonidos.fabrica * 100)
                    valor: Math.round(Sonidos.cuanto("aplicaciones.disenoVolumen") * 100)
                    textoValor: valor + "%"
                    onMovido: v => Sonidos.poner("aplicaciones.disenoVolumen", v / 100)
                }
                AjusteNota { text: "Se crean y se asignan en el menú: elige una aplicación y abre Opciones > Perfil. Uno sirve para varias. Con varios fondos, se turnan. La canción no suena si ya hay música o si estás grabando." }
            }
            Apartado {
                parte: true
                titulo: "Ocultar al compartir"
                icono: "󰈉"
                AjusteTexto {
                    etiqueta: "Ventanas con estos títulos"
                    pista: "banco, correo, nómina"
                    palabras: "privadas navegador pestaña página privacidad grabar compartir pantalla screencast browser title hide"
                    valor: ajustes.datos.titulosPrivados.join(", ")
                    onCambiado: v => ajustes.datos.ponerTitulosPrivados(v)
                }
                AjusteNota { text: "Palabras de 3 letras o más, separadas con comas. Al compartir o grabar no sale ninguna ventana cuyo título las tenga, mientras las tenga: al cargar la página puede verse un instante. Una app completa se oculta en el menú > Opciones." }
            }
            Apartado {
                parte: true
                titulo: "Categorías"
                icono: "󰓹"
                AjusteNota { text: "Prendida: su icono se ve siempre en la barra del menú. Apagada: sale al poner el cursor sobre «Todas». Las flechas cambian el orden." }
                Repeater {
                    model: ScriptModel { values: ajustes.categorias }
                    RowLayout {
                        id: renglon
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 8
                        AjusteInterruptor {
                            etiqueta: renglon.modelData
                            palabras: "categorías iconos barra menú siempre visible orden categories"
                            activo: ajustes.datos.fijas.includes(renglon.modelData)
                            onCambiado: v => ajustes.fijar(renglon.modelData, v)
                        }
                        BotonChico { enabled: renglon.index > 0; opacity: enabled ? 1 : 0.3; icono: "󰁝"; ayuda: "Antes"; onPulsado: ajustes.mover(renglon.modelData, -1) }
                        BotonChico { enabled: renglon.index < ajustes.categorias.length - 1; opacity: enabled ? 1 : 0.3; icono: "󰁅"; ayuda: "Después"; onPulsado: ajustes.mover(renglon.modelData, 1) }
                    }
                }
            }
        }
    }
}
