import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.nucleo
import "util.js" as Util

// Lo que el modulo de audio pone en los ajustes: volumen, salida, entrada y aplicaciones.
Scope {
    Component.onCompleted: Secciones.registrar("audio", 10, bloque, "dispositivos", "Audio", "󰕾")
    Component.onDestruction: Secciones.quitar("audio")

    Component {
        id: bloque
        Bloque {
            id: menu
            // Si todo cabe, la rueda cambia el volumen; si no, desplaza el menu.
            readonly property bool fija: lateral !== null && !lateral.desborda

            readonly property var aparatos: Pipewire.nodes.values.filter(n => n.audio !== null && !n.isStream)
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
                titulo: "Salida"
                icono: "󰓃"
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Dispositivo"
                    opciones: JSON.parse(menu.textoSalidas)
                    valor: (menu.salidaPedida ?? menu.salida)?.id
                    onElegido: v => { menu.salidaPedida = menu.salidas.find(n => n.id === v); Pipewire.preferredDefaultAudioSink = menu.salidaPedida; }
                }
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
        }
    }
}
