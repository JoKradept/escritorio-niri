import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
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
                    detalle: "Un anillo a la derecha al cambiarlos con las teclas"
                    palabras: "anillo teclas silencio micrófono osd volume brightness overlay popup"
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

            // Sombra solo del lado de las perillas: lo demas de la pantalla se sigue viendo.
            Rectangle {
                width: 300
                height: parent.height
                opacity: zona.opacity
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Tema.velar(0.75, "volumenes.sombra") }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: lanzador.cerrar() }

            Item {
                id: zona
                anchors.fill: parent
                focus: true
                opacity: 0
                NumberAnimation on opacity { to: ventana.saliendo ? 0 : 1; duration: Movimiento.ms(100) }
                Component.onCompleted: forceActiveFocus()
                Keys.onEscapePressed: lanzador.cerrar()

                // VolumeOverlay: el general arriba y en grande, los demas en fila debajo, al centro del alto.
                readonly property int orilla: 10
                readonly property int espacio: 10
                readonly property int fila: 100 + espacio

                PerillaNodo {
                    id: general
                    x: zona.orilla
                    y: Math.round((zona.height - tamano - zona.fila * (pila.visible ? 3 : 2)) / 2)
                    tamano: 140
                    tono: "#bb1177"
                    etiqueta: "General"
                    paso: lanzador.paso / 100
                    tope: lanzador.tope / 100
                    nodos: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []

                    BotonRedondo {
                        x: general.tamano + 10 + general.anchoPildora + 10
                        anchors.verticalCenter: parent.verticalCenter
                        tamano: 34
                        icono: "󰒓"
                        onPulsado: Secciones.abrir("audio", "audio")
                    }
                }
                PerillaNodo {
                    id: micro
                    x: zona.orilla
                    y: general.y + general.height + zona.espacio
                    tono: "#2299bb"
                    etiqueta: "Micrófono"
                    paso: lanzador.paso / 100
                    nodos: Pipewire.defaultAudioSource ? [Pipewire.defaultAudioSource] : []
                }

                PerillaPanel {
                    id: brillo
                    x: zona.orilla
                    y: micro.y + micro.height + zona.espacio
                    tono: "#2299bb"
                    etiqueta: "Brillo"
                    paso: lanzador.paso / 100
                    icono: "󰖨"
                    iconoPulsable: false
                    listo: Brillo.monitores.length > 0
                    valor: Brillo.promedio
                    onMovido: v => Brillo.mover(v - valor)      // todos a la vez, sin igualarlos
                    Component.onCompleted: Brillo.leer()
                }
                // Solo se ve; el modo de energia esta en la barra.
                PerillaPanel {
                    id: pila
                    readonly property var bateria: UPower.displayDevice
                    readonly property bool baja: UPower.onBattery && valor <= 0.2
                    visible: bateria?.isLaptopBattery ?? false
                    x: zona.orilla
                    y: brillo.y + brillo.height + zona.espacio
                    tono: baja ? Tema.rojo : "#2299bb"
                    activa: baja
                    etiqueta: "Batería"
                    icono: Tema.pila(valor, !UPower.onBattery)
                    soloVer: true
                    valor: bateria?.percentage ?? 0
                }
            }
        }
    }
}
