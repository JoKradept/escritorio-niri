import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Lo que la barra pone en los ajustes (Super+O): un bloque de la barra y otro de las notificaciones.
Scope {
    id: ajustes

    property var barra
    property var avisos
    property var con                // Conexiones: para saber si hay VPN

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
        { clave: "vpn", texto: "Escudo de VPN activa", palabras: "wireguard" },
        { clave: "internet", texto: "Conexiones", palabras: "internet wifi bluetooth network" },
        { clave: "usb", texto: "Memorias USB", palabras: "pendrive drive" },
        { clave: "musica", texto: "Reproductor de música", palabras: "canción pausa siguiente media player" },
        { clave: "audio", texto: "Audio", palabras: "volumen sonido volume" },
        { clave: "energia", texto: "Energía o brillo", palabras: "batería battery brightness power" },
        { clave: "avisos", texto: "Botón de notificaciones", palabras: "campana bell notifications" }
    ]

    readonly property var piezas: [
        { clave: "compartiendo", texto: "Compartiendo pantalla" },
        { clave: "graficas", texto: "Gráficas de RAM, CPU y GPU" },
        { clave: "musica", texto: "Música" },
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
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Texto {
                        Layout.fillWidth: true
                        text: "Exacto, en ms (hasta 5000)"
                        tipo: "etiqueta"
                        tono: Tema.textoSuave
                    }
                    CampoClave {
                        id: espera
                        Layout.fillWidth: false
                        Layout.preferredWidth: 140
                        secreto: false
                        pista: "ms"
                        texto: String(ajustes.barra.espera)
                        onAceptado: {
                            const ms = parseInt(texto, 10);
                            if (!isNaN(ms)) ajustes.barra.ponerEspera(Math.max(0, Math.min(5000, ms)));
                            texto = String(ajustes.barra.espera);
                        }
                    }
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
                AjusteInterruptor {
                    property bool disponible: ajustes.barra.hayPila
                    etiqueta: "Porcentaje de batería"
                    detalle: "Junto al reloj, cuando no está enchufada"
                    palabras: "pila battery percentage"
                    predeterminado: true
                    activo: ajustes.barra.ver("bateria")
                    onCambiado: v => ajustes.poner("barra.bateria", v, true)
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
            }
            Apartado {
                parte: true
                titulo: "Siempre a la vista"
                icono: "󰐃"
                Texto { Layout.fillWidth: true; Layout.leftMargin: 6; wrapMode: Text.Wrap; tipo: "etiqueta"; tono: Tema.textoSuave; text: "Se ven aunque no esté la barra (o clic derecho en ella)" }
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
                    etiqueta: "Ocultar en pantalla compartida"
                    palabras: "grabar privacidad screencast"
                    predeterminado: true
                    activo: ajustes.avisos.privado
                    tono: Tema.rojo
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
                AjusteSombra { clave: "notificaciones.sombra"; etiqueta: "Fondo oscuro de imágenes"; parteBarra: 0.5 }
                // Apps silenciadas: no salen en pantalla (se guardan en el panel). Apagar le quita el silencio.
                Texto {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    text: ajustes.avisos.silenciadas.length > 0 ? "Apps silenciadas" : "Ninguna app silenciada (se silencian desde su notificación)"
                    tipo: ajustes.avisos.silenciadas.length > 0 ? "etiqueta" : "detalle"
                    wrapMode: Text.Wrap
                }
                Repeater {
                    model: ajustes.avisos.silenciadas
                    AjusteInterruptor {
                        required property string modelData
                        etiqueta: "󰂛  " + modelData
                        activo: true
                        tono: Tema.rosa
                        onCambiado: v => { if (!v) ajustes.avisos.quitarSilencio(modelData); }
                    }
                }
                BotonAncho {
                    Layout.fillWidth: true
                    implicitHeight: 38
                    texto: "Borrar todas las notificaciones (" + ajustes.avisos.lista.length + ")"
                    tono: Tema.rosa
                    habilitado: ajustes.avisos.lista.length > 0
                    onPulsado: ajustes.avisos.cerrarTodas()
                }
            }
        }
    }
}
