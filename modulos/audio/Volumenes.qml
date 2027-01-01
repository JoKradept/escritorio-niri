import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.nucleo

// Perillas a la izquierda, como el volumen de osu!. Atajo: Super+A.
//   qs -c escritorio ipc call audio alternar
// Arriba y en grande el volumen general (con el engrane al panel de ajustes, donde esta el volumen de
// cada aplicacion); debajo el microfono, el brillo de todos los monitores y la bateria.
Lanzador {
    id: lanzador
    nombre: "audio"

    // ---- la rueda de las perillas (en los ajustes)
    readonly property int paso: Preferencias.leer("volumenes.paso", 5)
    readonly property int tope: Preferencias.leer("volumenes.tope", 100)
    function poner(clave, v, fabrica) { Preferencias.poner("volumenes." + clave, v === fabrica ? undefined : v); }
    Component.onCompleted: {
        Secciones.registrar("volumenes", 60, bloque, "escritorio", "Volumen y brillo", "󰕾");
        Secciones.registrar("sonidos", 55, bloqueSonidos, "escritorio", "Sonidos", "󰎈");
    }
    Component.onDestruction: { Secciones.quitar("volumenes"); Secciones.quitar("sonidos"); }
    Component {
        id: bloqueSonidos
        Bloque {
            Apartado {
                titulo: "Sonidos"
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
                        predeterminado: 40
                        valor: Sonidos.cuanto(modelData.clave) * 100
                        textoValor: Sonidos.mudos.includes(modelData.clave) ? "en silencio" : Math.round(valor) + "%"
                        onMovido: v => Sonidos.poner(modelData.clave, v / 100)
                    }
                }
                AjusteNota { text: "Son los de osu!. Suave suena más bajito y se calla al pasar el ratón, escribir y mover barras. Mientras grabas la pantalla no suena nada. Los volúmenes también están en la barra, en Audio." }
            }
        }
    }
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
                    etiqueta: "Tope"
                    palabras: "rueda volumen máximo amplificar arriba de 100 boost max volume"
                    minimo: 100
                    maximo: 150
                    paso: 5
                    predeterminado: 100
                    peligro: 100
                    valor: lanzador.tope
                    textoValor: valor + "%"
                    onMovido: v => lanzador.poner("tope", Math.round(v), 100)
                }
                AjusteNota { text: "Es para la rueda en las perillas y sobre los botones de volumen y brillo de la barra. El tope es del volumen general. Las teclas de volumen no cambian." }
            }
        }
    }

    panel: Component {
        PanelWindow {
            id: ventana
            property bool saliendo: false       // lo pone Lanzador al cerrar

            Component.onCompleted: { Paneles.conVolumen++; Paneles.conBrillo++; }
            Component.onDestruction: { Paneles.conVolumen--; Paneles.conBrillo--; }
            PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(n => n) }

            screen: lanzador.pantalla
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-volumenes"
            WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            mask: saliendo ? sinRaton : null
            Region { id: sinRaton }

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
