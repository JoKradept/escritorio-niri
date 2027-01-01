import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.nucleo

// Las perillas de Super+A con su sombra, en la orilla elegida en los ajustes. Entran deslizandose desde ella. Las usan el
// panel (Volumenes) y el aviso de las teclas y de la orilla (AvisoVolumen).
Item {
    id: zona

    property bool saliendo: false
    property bool aviso: false          // sin el engrane ni la bateria
    property string movida: ""          // la que se resalta: "salida", "micro" o "brillo"
    readonly property real paso: Preferencias.leer("volumenes.paso", 5) / 100

    property bool lista: false
    Component.onCompleted: lista = true
    opacity: lista && !saliendo ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(zona.saliendo ? 200 : 100) } }
    readonly property bool derecha: Preferencias.leer("volumenes.orilla", "izquierda") === "derecha"
    Resorte { id: entra; inicio: 0; meta: zona.lista && !zona.saliendo ? 1 : 0; dura: zona.saliendo ? 300 : 500 }
    function lado(ancho) { const x = orilla - (1 - entra.valor) * (ancho + orilla); return derecha ? width - ancho - x : x; }
    // Lo que se puede tocar: la columna de circulos.
    readonly property real alto: brillo.y + brillo.height - general.y

    // Sombra solo de este lado: lo demas de la pantalla se sigue viendo.
    Rectangle {
        width: 300
        height: parent.height
        x: zona.derecha ? zona.width - width : 0
        rotation: zona.derecha ? 180 : 0
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Tema.velar(0.75, "volumenes.sombra") }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // VolumeOverlay: el general arriba y en grande, los demas en fila debajo, al centro del alto.
    readonly property int orilla: 10
    readonly property int espacio: 10
    readonly property int fila: 100 + espacio

    PerillaNodo {
        id: general
        x: zona.lado(tamano)
        volteada: zona.derecha
        y: Math.round((zona.height - tamano - zona.fila * (pila.visible ? 3 : 2)) / 2)
        tamano: 140
        tono: "#bb1177"
        activa: zona.movida === "salida"
        etiqueta: "General"
        paso: zona.paso
        nodos: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []

        BotonRedondo {
            x: zona.derecha ? -20 - general.anchoPildora - width : general.tamano + 10 + general.anchoPildora + 10
            anchors.verticalCenter: parent.verticalCenter
            tamano: 34
            icono: "󰒓"
            visible: !zona.aviso
            onPulsado: Secciones.abrir("audio")
        }
    }
    PerillaNodo {
        id: micro
        x: zona.lado(tamano)
        volteada: zona.derecha
        y: general.y + general.height + zona.espacio
        tono: "#2299bb"
        activa: zona.movida === "micro"
        etiqueta: "Micrófono"
        paso: zona.paso
        nodos: Pipewire.defaultAudioSource ? [Pipewire.defaultAudioSource] : []
    }

    PerillaPanel {
        id: brillo
        x: zona.lado(tamano)
        volteada: zona.derecha
        y: micro.y + micro.height + zona.espacio
        tono: "#2299bb"
        activa: zona.movida === "brillo"
        etiqueta: "Brillo"
        paso: zona.paso
        icono: "󰖨"
        iconoPulsable: false
        listo: Brillo.monitores.length > 0
        valor: Brillo.promedio
        onMovido: v => Brillo.mover(v - valor)      // todos a la vez, sin igualarlos
    }
    // Solo se ve; el modo de energia esta en la barra.
    PerillaPanel {
        id: pila
        readonly property var bateria: UPower.displayDevice
        readonly property bool baja: UPower.onBattery && valor <= 0.2
        visible: !zona.aviso && (bateria?.isLaptopBattery ?? false)
        x: zona.lado(tamano)
        volteada: zona.derecha
        y: brillo.y + brillo.height + zona.espacio
        tono: baja ? Tema.rojo : "#2299bb"
        activa: baja
        etiqueta: "Batería"
        icono: Tema.pila(valor, !UPower.onBattery)
        soloVer: true
        valor: bateria?.percentage ?? 0
    }
}
