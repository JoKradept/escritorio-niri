import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Lo que la barra pone en los ajustes (Super+O): un bloque de la barra y otro de las notificaciones.
Scope {
    id: ajustes

    property var barra
    property var avisos
    property var act               // Actualizaciones
    property var con                // Conexiones: para saber si hay VPN
    property var acciones

    Component.onCompleted: {
        Secciones.registrar("barra", 10, bloque, "escritorio", "Barra", "󰕮");
        Secciones.registrar("notificaciones", 20, bloqueAvisos, "escritorio", "Notificaciones", "󰂚");
    }
    Component.onDestruction: { Secciones.quitar("barra"); Secciones.quitar("notificaciones"); }

    // Elegir el de fabrica borra la clave.
    function poner(clave, v, fabrica) { Preferencias.poner(clave, v === fabrica ? undefined : v); }
    readonly property var botones: [
        { clave: "espacios", texto: "Espacios de trabajo", palabras: "workspaces escritorios" },
        { clave: "ventanas", texto: "Ventanas abiertas", palabras: "títulos tareas taskbar window title" },
        { clave: "bandeja", texto: "Bandeja", palabras: "iconos system tray" },
        { clave: "fijar", texto: "Fijar la barra", palabras: "pin botón" },
        { clave: "canasta", texto: "Canasta", palabras: "arrastrar soltar archivos drop shelf drag portapapeles clipboard copiar grabar capturar video foto pantalla record screenshot" },
        { clave: "vpn", texto: "Escudo de VPN activa", palabras: "wireguard" },
        { clave: "internet", texto: "Internet", palabras: "conexiones wifi network vpn" },
        { clave: "bluetooth", texto: "Bluetooth", palabras: "audífonos aparatos devices" },
        { clave: "telefono", texto: "Teléfono", palabras: "phone kde connect celular" },
        { clave: "usb", texto: "Memorias USB", palabras: "pendrive drive" },
        { clave: "microfono", texto: "Micrófono", palabras: "silenciar mute mic" },
        { clave: "uso", texto: "Cámara o micrófono en uso", palabras: "privacidad webcam camera mic privacy cápsula" },
        { clave: "audio", texto: "Audio", palabras: "volumen sonido volume reproductor música canción media player" },
        { clave: "energia", texto: "Energía o brillo", palabras: "batería battery brightness power" },
        { clave: "avisos", texto: "Botón de notificaciones", palabras: "campana bell notifications" }
    ]

    readonly property var piezas: [
        { clave: "compartiendo", texto: "Compartiendo pantalla" },
        { clave: "graficas", texto: "Gráficas de RAM, CPU y GPU" },
        { clave: "avisos", texto: "Notificaciones sin ver" },
        { clave: "reloj", texto: "Reloj" }
    ]

    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Barra"
                icono: "󰕮"
                AjusteInterruptor {
                    etiqueta: "Fijada en la pantalla principal"
                    predeterminado: false
                    palabras: "panel taskbar fijar pin"
                    activo: ajustes.barra.fija
                    onCambiado: v => ajustes.barra.fijar(v)
                }
                AjusteInterruptor {
                    etiqueta: "Internet y Bluetooth en grabaciones"
                    predeterminado: false
                    palabras: "compartir pantalla screencast privacidad"
                    activo: ajustes.barra.mostrarInternet
                    onCambiado: v => ajustes.barra.ponerMostrarInternet(v)
                }
                AjusteSombra { clave: "barra.sombra" }
                // Cuanto espera el cursor en la orilla: barra de 0 a 1 s (paso de 10 ms; 150 por defecto)
                // y, para algo exacto o mas largo, escrito a mano en ms.
                Ajuste {
                    Layout.fillWidth: true
                    etiqueta: "Espera arriba"
                    palabras: "retraso aparecer esconder auto hide delay"
                    minimo: 0
                    maximo: 1000
                    paso: 10
                    predeterminado: 150
                    valor: Math.min(1000, ajustes.barra.espera)
                    textoValor: ajustes.barra.espera === 0 ? "al instante" : ajustes.barra.espera + " ms"
                    onMovido: v => ajustes.barra.ponerEspera(Math.round(v / 10) * 10)
                }
                AjusteTexto {
                    etiqueta: "Espera exacta, en ms (hasta 5000)"
                    pista: "ms"
                    valor: String(ajustes.barra.espera)
                    valido: t => /^\d+$/.test(t)
                    onCambiado: v => ajustes.barra.ponerEspera(Math.min(5000, parseInt(v, 10)))
                }
            }
            Apartado {
                parte: true
                titulo: "Reloj"
                icono: "󰥔"
                AjusteInterruptor {
                    etiqueta: "Mostrar el reloj"
                    palabras: "hora clock time"
                    predeterminado: true
                    activo: ajustes.barra.ver("reloj")
                    onCambiado: v => ajustes.poner("barra.reloj", v, true)
                }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Formato de la hora"
                    palabras: "12 24 horas am pm reloj clock"
                    predeterminado: true
                    opciones: [{ valor: true, texto: "12 horas (a.m. y p.m.)" }, { valor: false, texto: "24 horas" }]
                    valor: ajustes.barra.doceHoras
                    onElegido: v => ajustes.poner("barra.doceHoras", v, true)
                }
                AjusteInterruptor {
                    etiqueta: "Segundos"
                    palabras: "reloj hora seconds"
                    predeterminado: true
                    activo: ajustes.barra.conSegundos
                    onCambiado: v => ajustes.poner("barra.segundos", v, true)
                }
                AjusteInterruptor {
                    etiqueta: "Fecha"
                    palabras: "reloj día date calendario"
                    predeterminado: true
                    activo: ajustes.barra.ver("fecha")
                    onCambiado: v => ajustes.poner("barra.fecha", v, true)
                }
            }
            Apartado {
                parte: true
                titulo: "Botones de la barra"
                icono: "󰍜"
                Repeater {
                    model: ajustes.botones
                    AjusteInterruptor {
                        required property var modelData
                        property bool disponible: modelData.clave !== "vpn" || ajustes.con.nombresWg.length > 0
                        etiqueta: modelData.texto
                        palabras: "barra mostrar ocultar " + modelData.palabras
                        predeterminado: true
                        activo: ajustes.barra.ver(modelData.clave)
                        onCambiado: v => ajustes.poner("barra." + modelData.clave, v, true)
                    }
                }
                AjusteInterruptor {
                    etiqueta: "Nivel del volumen"
                    detalle: "La barrita junto al icono de audio"
                    palabras: "porcentaje número barrita sonido volume level"
                    predeterminado: true
                    activo: ajustes.barra.ver("volumen")
                    onCambiado: v => ajustes.poner("barra.volumen", v, true)
                }
                AjusteInterruptor {
                    property bool disponible: ajustes.barra.hayPila
                    etiqueta: "Porcentaje de batería"
                    detalle: "Junto al icono de energía"
                    palabras: "pila número battery percentage"
                    predeterminado: true
                    activo: ajustes.barra.ver("bateria")
                    onCambiado: v => ajustes.poner("barra.bateria", v, true)
                }
            }
            Apartado {
                parte: true
                titulo: "Clics en los botones"
                icono: "󰍽"
                AjusteNota { text: "El clic normal abre la ventanita de cada botón. Aquí eliges los otros dos." }
                Repeater {
                    model: ajustes.acciones.lista
                    Selector {
                        required property var modelData
                        readonly property string fabrica: modelData.boton[modelData.clic]
                        Layout.fillWidth: true
                        Layout.bottomMargin: empuje
                        listaRecta: true
                        etiqueta: modelData.boton.texto + (modelData.clic === "derecho" ? ": clic derecho" : ": clic de la rueda")
                        palabras: "barra botón ratón medio scroll right middle click"
                        predeterminado: fabrica
                        opciones: modelData.boton.acciones.map(a => ({ valor: a.v, texto: a.t }))
                        valor: ajustes.acciones.elegida(modelData.boton.clave, modelData.clic).v
                        onElegido: v => ajustes.poner(ajustes.acciones.clave(modelData.boton.clave, modelData.clic), v, fabrica)
                    }
                }
            }
            Apartado {
                parte: true
                titulo: "Siempre a la vista"
                icono: "󰐃"
                AjusteNota { text: "Se ven aunque no esté la barra." }
                Repeater {
                    model: ajustes.piezas
                    AjusteInterruptor {
                        required property var modelData
                        etiqueta: modelData.texto
                        palabras: "fijar pin siempre"
                        predeterminado: false
                        activo: ajustes.barra.fijos.includes(modelData.clave)
                        onCambiado: ajustes.barra.alternarFijo(modelData.clave)
                    }
                }
            }
        }
    }

    Component {
        id: bloqueAvisos
        Bloque {
            Apartado {
                titulo: "Notificaciones"
                icono: "󰂚"
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Modo"
                    palabras: "no molestar silencio do not disturb dnd"
                    predeterminado: "normal"
                    opciones: [
                        { valor: "normal", texto: "Normal: todo el aviso" },
                        { valor: "discreto", texto: "Discreto: solo una señal" },
                        { valor: "nomolestar", texto: "No molestar: nada" }
                    ]
                    valor: ajustes.avisos.modo
                    onElegido: v => ajustes.avisos.ponerModo(v)
                }
                AjusteInterruptor {
                    etiqueta: "Actualizaciones del sistema"
                    detalle: "Las busca cada 6 horas, también las del AUR, y salen arriba de tus avisos."
                    palabras: "updates pacman yay aur paquetes upgrade"
                    predeterminado: true
                    activo: ajustes.act.quiere
                    onCambiado: v => ajustes.poner("notificaciones.actualizaciones", v, true)
                }
                AjusteBoton {
                    visible: ajustes.act.quiere
                    etiqueta: ajustes.act.lista.length === 0 ? "Todo al día" : ajustes.act.lista.length + " pendientes"
                    detalle: ajustes.act.fallo ? "No se pudo buscar. Revisa tu conexión." : ajustes.act.cuando > 0 ? "Última búsqueda: " + new Date(ajustes.act.cuando).toLocaleString(Qt.locale("es_MX"), "d MMM, h:mm ap") : ""
                    palabras: "updates buscar actualizar"
                    texto: ajustes.act.buscando ? "Buscando…" : "Buscar ahora"
                    habilitado: !ajustes.act.buscando
                    onPulsado: ajustes.act.revisar()
                }
                AjusteInterruptor {
                    etiqueta: "Avisos cortos"
                    detalle: "Abajo de la pantalla y por dos segundos: mayúsculas, números y el cargador."
                    palabras: "caps lock num lock mayúsculas teclado cargador osd"
                    predeterminado: true
                    activo: Preferencias.leer("notificaciones.cortos", true) !== false
                    onCambiado: v => ajustes.poner("notificaciones.cortos", v, true)
                }
                AjusteInterruptor {
                    etiqueta: "Ocultar en pantalla compartida"
                    palabras: "grabar privacidad screencast"
                    predeterminado: true
                    activo: ajustes.avisos.privado
                    onCambiado: v => ajustes.avisos.ponerPrivado(v)
                }
                AjusteInterruptor {
                    etiqueta: "No molestar a pantalla completa"
                    detalle: "Con un juego o una app a pantalla completa. Las urgentes sí salen"
                    palabras: "juego fullscreen dnd do not disturb"
                    predeterminado: false
                    activo: ajustes.avisos.callarCompleta
                    onCambiado: v => ajustes.poner("notificaciones.enCompleta", v, false)
                }
                AjusteInterruptor {
                    etiqueta: "No molestar al compartir pantalla"
                    detalle: "También mientras grabas. Las urgentes sí salen"
                    palabras: "screencast presentación dnd do not disturb"
                    predeterminado: false
                    activo: ajustes.avisos.callarCompartiendo
                    onCambiado: v => ajustes.poner("notificaciones.alCompartir", v, false)
                }
                Ajuste {
                    Layout.fillWidth: true
                    etiqueta: "Duración"
                    palabras: "tiempo en pantalla segundos timeout duration popup"
                    minimo: 2
                    maximo: 30
                    paso: 1
                    predeterminado: 6
                    valor: ajustes.avisos.duracion / 1000
                    textoValor: valor + " s"
                    onMovido: v => ajustes.poner("notificaciones.duracion", Math.round(v), 6)
                }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Esquina"
                    palabras: "posición lugar arriba abajo position corner"
                    predeterminado: "ad"
                    opciones: [
                        { valor: "ad", texto: "Arriba a la derecha" }, { valor: "ai", texto: "Arriba a la izquierda" },
                        { valor: "bd", texto: "Abajo a la derecha" }, { valor: "bi", texto: "Abajo a la izquierda" }
                    ]
                    valor: Preferencias.leer("notificaciones.esquina", "ad")
                    onElegido: v => ajustes.poner("notificaciones.esquina", v, "ad")
                }
                Ajuste {
                    Layout.fillWidth: true
                    etiqueta: "A la vez"
                    palabras: "en pantalla máximo cuántas límite max visible"
                    minimo: 1
                    maximo: 8
                    paso: 1
                    predeterminado: 4
                    valor: ajustes.avisos.maximo
                    textoValor: "" + valor
                    onMovido: v => ajustes.poner("notificaciones.maximo", Math.round(v), 4)
                }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Guardar en el historial"
                    palabras: "cuántas límite history"
                    predeterminado: 0
                    opciones: [{ valor: 0, texto: "Todas" }, { valor: 20, texto: "20" }, { valor: 50, texto: "50" }, { valor: 100, texto: "100" }, { valor: 200, texto: "200" }]
                    valor: ajustes.avisos.historial
                    onElegido: v => ajustes.poner("notificaciones.historial", v, 0)
                }
                AjusteSombra { clave: "notificaciones.sombra"; etiqueta: "Fondo oscuro de imágenes"; }
                // Apps silenciadas: no salen en pantalla (se guardan en el panel). Apagar le quita el silencio.
                AjusteNota { text: ajustes.avisos.silenciadas.length > 0 ? "Apps silenciadas" : "Ninguna app silenciada (se silencian desde su notificación)" }
                Repeater {
                    model: ajustes.avisos.silenciadas
                    AjusteInterruptor {
                        required property string modelData
                        etiqueta: "󰂛  " + modelData
                        activo: true
                        onCambiado: v => { if (!v) ajustes.avisos.quitarSilencio(modelData); }
                    }
                }
                BotonAjuste {
                    Layout.fillWidth: true
                    texto: "Borrar todas las notificaciones (" + ajustes.avisos.lista.length + ")"
                    tono: "#cc3378"
                    habilitado: ajustes.avisos.lista.length > 0
                    onPulsado: ajustes.avisos.cerrarTodas()
                }
            }
        }
    }
}
