import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.nucleo

// Las perillas de Super+A con su sombra a la izquierda. Las usan el panel (Volumenes) y el aviso de las teclas (AvisoVolumen).
Item {
    id: zona

    property bool saliendo: false
    property bool aviso: false          // solo se ve: sin el engrane
    property string movida: ""          // la que se resalta: "salida", "micro" o "brillo"
    readonly property real paso: Preferencias.leer("volumenes.paso", 5) / 100
    readonly property real tope: Preferencias.leer("volumenes.tope", 100) / 100

    property bool lista: false
    Component.onCompleted: lista = true
    opacity: lista && !saliendo ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(100) } }

    // Sombra solo de este lado: lo demas de la pantalla se sigue viendo.
    Rectangle {
        width: 300
        height: parent.height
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
        x: zona.orilla
        y: Math.round((zona.height - tamano - zona.fila * (pila.visible ? 3 : 2)) / 2)
        tamano: 140
        tono: "#bb1177"
        activa: zona.movida === "salida"
        etiqueta: "General"
        paso: zona.paso
        tope: zona.tope
        nodos: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []

        BotonRedondo {
            x: general.tamano + 10 + general.anchoPildora + 10
            anchors.verticalCenter: parent.verticalCenter
            tamano: 34
            icono: "󰒓"
            visible: !zona.aviso
            onPulsado: Secciones.abrir("audio")
        }
    }
    PerillaNodo {
        id: micro
        x: zona.orilla
        y: general.y + general.height + zona.espacio
        tono: "#2299bb"
        activa: zona.movida === "micro"
        etiqueta: "Micrófono"
        paso: zona.paso
        nodos: Pipewire.defaultAudioSource ? [Pipewire.defaultAudioSource] : []
    }

    PerillaPanel {
        id: brillo
        x: zona.orilla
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
