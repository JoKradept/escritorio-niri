import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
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
                    etiqueta: "Tope del volumen general"
                    palabras: "rueda oídos audífonos volumen máximo amplificar arriba de 100 boost max volume"
                    minimo: 10
                    maximo: 150
                    paso: 1
                    predeterminado: 46
                    peligro: 60
                    valor: Math.round(Volumen.tope * 100)
                    textoValor: valor + "%"
                    onMovido: v => lanzador.poner("tope", Math.round(v), 46)
                }
                AjusteNota { text: "Es para la rueda en las perillas y sobre los botones de volumen y brillo de la barra. El tope cuida tus oídos: el volumen general no pasa de ahí, tampoco con las teclas ni desde otro programa." }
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
