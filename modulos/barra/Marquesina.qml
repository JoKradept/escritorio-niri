import QtQuick
import qs.nucleo

// Texto centrado (o a la izquierda con `centrado: false`); si no cabe, corre de lado como en osu!.
Item {
    id: marq
    property string texto: ""
    property real osu: 25
    property bool centrado: true
    property int peso: Font.Normal
    readonly property bool larga: uno.implicitWidth > width
    height: uno.implicitHeight
    clip: true
    Row {
        x: marq.larga ? -corre.avance : marq.centrado ? (marq.width - uno.implicitWidth) / 2 : 0
        spacing: 40
        Letra { id: uno; text: marq.texto; osu: marq.osu; peso: marq.peso; elide: Text.ElideNone }
        Letra { visible: marq.larga; text: marq.texto; osu: marq.osu; peso: marq.peso; elide: Text.ElideNone }
    }
    // Espera 1.5 s y corre a 40 px por segundo. Con Ritmo: una animacion infinita redibuja en cada refresco.
    Ritmo {
        adorno: false
        id: corre
        property double inicio: 0
        readonly property real avance: Math.max(0, (t - inicio) % (1500 + (uno.implicitWidth + 40) * 25) - 1500) / 25
        activo: marq.larga && marq.visible && (marq.Window.window?.visible ?? false)
    }
    onTextoChanged: corre.inicio = corre.t
}
