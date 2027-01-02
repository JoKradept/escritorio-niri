import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.nucleo
import "util.js" as Util
import "eq.js" as Eq

// Lo que el modulo de audio pone en los ajustes: volumen, salida, entrada, aplicaciones y los sonidos del escritorio.
Scope {
    Mezcla { id: mezcla }
    Component.onCompleted: Secciones.registrar("audio", 10, bloque, "dispositivos", "Audio", "󰕾")
    Component.onDestruction: Secciones.quitar("audio")

    Component {
        id: bloque
        Bloque {
            id: menu
            // Si todo cabe, la rueda cambia el volumen; si no, desplaza el menu.
            readonly property bool fija: lateral !== null && !lateral.desborda

            readonly property var aparatos: Pipewire.nodes.values.filter(n => n.audio !== null && !n.isStream && !/^escritorio-/.test(n.name))
            readonly property var salidas: aparatos.filter(n => n.isSink)
            readonly property var entradas: aparatos.filter(n => Util.esEntrada(n))
            readonly property var salida: Pipewire.defaultAudioSink
            readonly property var entrada: Pipewire.defaultAudioSource
            // Lo que se pidio con un clic: se marca al instante, sin esperar a PipeWire.
            property var salidaPedida: null
            property var entradaPedida: null
            onSalidaChanged: salidaPedida = null
            onEntradaChanged: entradaPedida = null
            // En texto: si nada cambio no avisa, y el Selector abierto no se rehace con cada sonido que entra o sale.
            readonly property string textoSalidas: JSON.stringify(salidas.map(n => ({ valor: n.id, texto: Util.nombre(n) })))
            readonly property string textoEntradas: JSON.stringify(entradas.map(n => ({ valor: n.id, texto: Util.nombre(n) })))

            PwObjectTracker { objects: menu.aparatos }
            Component.onCompleted: Paneles.conVolumen++
            Component.onDestruction: Paneles.conVolumen--
            Flujos { id: flujos }

            Apartado {
                titulo: "Audio"
                icono: "󰕾"
                Subtitulo { text: "Volumen" }
                FilaVolumen { nodos: menu.salida ? [menu.salida] : []; etiqueta: "General"; rueda: menu.fija }
                FilaVolumen { nodos: menu.entrada ? [menu.entrada] : []; etiqueta: "Micrófono"; rueda: menu.fija }
            }
            Apartado {
                parte: true
                titulo: "Suena por"
                icono: "󰓃"
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Principal"
                    palabras: "salida dispositivo bocinas audífonos output"
                    opciones: JSON.parse(menu.textoSalidas)
                    valor: (menu.salidaPedida ?? menu.salida)?.id
                    onElegido: v => { menu.salidaPedida = menu.salidas.find(n => n.id === v); Pipewire.preferredDefaultAudioSink = menu.salidaPedida; }
                }
                Repeater {
                    model: ScriptModel { values: menu.salidas.filter(n => n !== menu.salida) }
                    AjusteInterruptor {
                        required property var modelData
                        etiqueta: "También " + Util.nombre(modelData)
                        detalle: "Suena a la vez, con su propio volumen. Las teclas mueven los dos."
                        palabras: "salida varias a la vez multiple outputs"
                        predeterminado: false
                        activo: mezcla.pedidas.includes(modelData.name)
                        onCambiado: v => mezcla.tambien(modelData, v)
                    }
                }
                AjusteNota { visible: mezcla.otras.length > 0; text: "Suenan a la vez. Por Bluetooth puede llegar un poco después." }
            }
            Apartado {
                parte: true
                titulo: "Ecualizador"
                icono: "󰺢"
                AjusteInterruptor {
                    etiqueta: "Ecualizador"
                    detalle: "Cambia el tono de todo lo que suena. Agrega un poco de retraso: apágalo para jugar."
                    palabras: "equalizer eq graves agudos bajos bass treble tono"
                    predeterminado: false
                    activo: mezcla.ecualiza
                    onCambiado: v => Preferencias.poner("audio.ecualizador", v || undefined)
                }
                Selector {
                    property bool disponible: mezcla.ecualiza
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Curva"
                    palabras: "ecualizador equalizer preset graves voz rock agudos"
                    opciones: [{ valor: "plano", texto: "Plano" }, { valor: "graves", texto: "Graves" }, { valor: "voz", texto: "Voz" }, { valor: "rock", texto: "Rock" }, { valor: "agudos", texto: "Agudos" }]
                        .concat(mezcla.nombreCurva === "propia" ? [{ valor: "propia", texto: "Propia" }] : [])
                    valor: mezcla.nombreCurva
                    onElegido: v => { if (Eq.CURVAS[v]) mezcla.ponerCurva(Eq.CURVAS[v]); }
                }
                Bandas { disponible: mezcla.ecualiza; curva: mezcla.curva; onMovida: l => mezcla.ponerCurva(l) }
                AjusteNota { visible: mezcla.ecualiza; text: mezcla.bajado > -0.05 ? "Nada suena más fuerte que sin ecualizador." : "Todo baja " + (-mezcla.bajado).toFixed(1).replace(".", ",") + " dB para que nada suene más fuerte que sin ecualizador." }
            }

            Apartado {
                parte: true
                titulo: "Entrada"
                icono: "󰍬"
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Dispositivo"
                    opciones: JSON.parse(menu.textoEntradas)
                    valor: (menu.entradaPedida ?? menu.entrada)?.id
                    onElegido: v => { menu.entradaPedida = menu.entradas.find(n => n.id === v); Pipewire.preferredDefaultAudioSource = menu.entradaPedida; }
                }
                Medidor {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    izquierda: "Nivel"
                    enVivo: true
                    fraccion: menu.entrada && menu.entrada.audio && !menu.entrada.audio.muted ? Math.min(1, pico.peak) : 0
                }
                PwNodePeakMonitor { id: pico; node: menu.entrada }
            }

            Apartado {
                parte: true
                titulo: "Aplicaciones"
                icono: "󰀻"
                Texto { visible: flujos.lista && flujos.apps.length === 0; text: "Ninguna aplicación está sonando"; tipo: "etiqueta" }
                Repeater {
                    model: ScriptModel { values: flujos.apps; objectProp: "clave" }
                    FilaVolumen {
                        id: renglon
                        required property var modelData
                        nodos: modelData.nodos
                        etiqueta: quien.texto
                        rueda: menu.fija
                        NombreApp { id: quien; nodo: renglon.nodo }
                    }
                }
            }

            Apartado {
                parte: true
                titulo: "Sonidos del escritorio"
                icono: "󰎈"
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Perfil"
                    palabras: "sonidos de la interfaz silencio mudo clic efectos osu sound effects mute"
                    predeterminado: "suave"
                    opciones: [
                        { valor: "mudo", texto: "Mudo: nada" },
                        { valor: "suave", texto: "Suave: clics, paneles y avisos" },
                        { valor: "osu", texto: "osu!: todo, como en el juego" }
                    ]
                    valor: Sonidos.perfil
                    onElegido: v => Preferencias.poner("sonidos.perfil", v === "suave" ? undefined : v)
                }
                Repeater {
                    model: Sonidos.tipos
                    Ajuste {
                        required property var modelData
                        property bool disponible: Sonidos.perfil !== "mudo"
                        Layout.fillWidth: true
                        etiqueta: modelData.texto
                        palabras: "sonidos volumen " + modelData.palabras
                        minimo: 0
                        maximo: 100
                        paso: 5
                        predeterminado: Math.round(Sonidos.fabrica * 100)
                        valor: Math.round(Sonidos.cuanto(modelData.clave) * 100)
                        textoValor: Sonidos.mudos.includes(modelData.clave) ? "en silencio" : Math.round(valor) + "%"
                        onMovido: v => Sonidos.poner(modelData.clave, v / 100)
                    }
                }
                AjusteNota { text: "Son los de osu!. Suave suena más bajito y se calla al pasar el ratón, escribir y mover barras. Mientras grabas la pantalla no suena nada." }
            }
        }
    }
}
