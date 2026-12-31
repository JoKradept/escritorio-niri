import QtQuick
import qs.nucleo

// Un numero con - y +; la rueda tambien lo cambia.
Item {
    id: paso
    property int valor: 0
    property int minimo: 1
    property int maximo: 99
    property string unidad: ""
    property string ayuda: ""
    signal cambiado(int v)
    function mover(d) { const n = Math.max(minimo, Math.min(maximo, valor + d)); if (n !== valor) cambiado(n); }
    implicitWidth: 104
    implicitHeight: 34
    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 6; color: Tema.fondo }
    component Tecla: Letra {
        id: tecla
        property int cuanto: 1
        width: 30; height: parent.height
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        osu: 20; peso: Font.Bold
        tono: z.containsMouse ? Tema.acento : Tema.textoSuave
        MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: paso.mover(tecla.cuanto); onPressAndHold: sigue.start(); onReleased: sigue.stop() }
        Timer { id: sigue; interval: 60; repeat: true; onTriggered: paso.mover(tecla.cuanto) }
    }
    Tecla { text: "−"; cuanto: -1 }
    Letra { id: num; anchors.centerIn: parent; text: paso.valor + paso.unidad; osu: 15; peso: Font.Bold }
    Tecla { anchors.right: parent.right; text: "+" }
    WheelHandler { onWheel: e => paso.mover(e.angleDelta.y > 0 ? 1 : -1) }
    HoverHandler { id: sobre }
    Globo { visible: sobre.hovered; texto: paso.ayuda }
}
