import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.nucleo

// Perillas en una orilla (de fabrica, la izquierda), como el volumen de osu!. Atajo: Super+A.
//   qs -c escritorio ipc call audio alternar
// Arriba y en grande el volumen general (con el engrane al panel de ajustes, donde esta el volumen de
// cada aplicacion); debajo el microfono, el brillo de todos los monitores y la bateria.
Lanzador {
    id: lanzador
    nombre: "audio"

    // ---- la rueda de las perillas (en los ajustes)
    readonly property int paso: Preferencias.leer("volumenes.paso", 5)
    function poner(clave, v, fabrica) { Preferencias.poner("volumenes." + clave, v === fabrica ? undefined : v); }
    Component.onCompleted: Secciones.registrar("volumenes", 60, bloque, "escritorio", "Volumen y brillo", "󰕾")
    Component.onDestruction: Secciones.quitar("volumenes")
    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Volumen y brillo"
                icono: "󰕾"
                AjusteInterruptor {
                    etiqueta: "Aviso de volumen y brillo"
                    detalle: "Las perillas de Super+A al cambiarlos con las teclas"
                    palabras: "perillas teclas silencio micrófono osd volume brightness overlay popup"
                    predeterminado: true
                    activo: Preferencias.leer("volumenes.aviso", true) === true
                    onCambiado: v => lanzador.poner("aviso", v, true)
                }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Salen al llevar el ratón a"
                    palabras: "orilla borde lado perillas burbujas volumen izquierda derecha edge hover"
                    predeterminado: "izquierda"
                    opciones: [{ valor: "izquierda", texto: "La orilla izquierda" }, { valor: "derecha", texto: "La orilla derecha" }, { valor: "ninguna", texto: "Ninguna" }]
                    valor: Preferencias.leer("volumenes.orilla", "izquierda")
                    onElegido: v => lanzador.poner("orilla", v, "izquierda")
                }
                Ajuste {
                    property bool disponible: Preferencias.leer("volumenes.orilla", "izquierda") !== "ninguna"
                    Layout.fillWidth: true
                    etiqueta: "Espera en la orilla"
                    palabras: "retraso aparecer burbujas perillas delay"
                    minimo: 0
                    maximo: 1000
                    paso: 50
                    predeterminado: 250
                    valor: Preferencias.leer("volumenes.espera", 250)
                    textoValor: valor === 0 ? "al instante" : valor + " ms"
                    onMovido: v => lanzador.poner("espera", Math.round(v), 250)
                }
                AjusteSombra { clave: "volumenes.sombra" }
                Ajuste {
                    Layout.fillWidth: true
                    etiqueta: "Paso"
                    palabras: "rueda volumen brillo cuánto sube baja step scroll volume brightness"
                    minimo: 1
                    maximo: 20
                    paso: 1
                    predeterminado: 5
                    valor: lanzador.paso
                    textoValor: valor + "%"
                    onMovido: v => lanzador.poner("paso", Math.round(v), 5)
                }
                Ajuste {
                    Layout.fillWidth: true
                    etiqueta: "Máximo seguro"
                    palabras: "tope rueda oídos audífonos volumen general amplificar arriba de 100 boost max volume"
                    minimo: 30
                    maximo: 150
                    paso: 5
                    predeterminado: 60
                    peligro: 70
                    valor: Volumen.maximo
                    textoValor: valor + "%"
                    onMovido: v => lanzador.poner("maximo", Math.round(v), 60)
                }
                AjusteNota { text: "El paso es para la rueda y las teclas de volumen. El máximo cuida tus oídos: es a lo que suena el volumen general en 100 %, contado como lo cuentan otros programas. Si uno lo pasa, regresa." }
            }
        }
    }

    panel: Component {
        Hoja {
            id: ventana
            Component.onCompleted: { Paneles.conVolumen++; Paneles.conBrillo++; }
            Component.onDestruction: { Paneles.conVolumen--; Paneles.conBrillo--; }
            PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n) }

            screen: lanzador.pantalla
            MouseArea { anchors.fill: parent; onClicked: lanzador.cerrar() }
            PerillasPantalla {
                anchors.fill: parent
                saliendo: ventana.saliendo
                focus: true
                Component.onCompleted: { forceActiveFocus(); Brillo.leer(); }
                Keys.onEscapePressed: lanzador.cerrar()
            }
        }
    }
}
