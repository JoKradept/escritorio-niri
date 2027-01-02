import QtQuick
import QtQuick.Layouts
import qs.nucleo
import "eq.js" as Eq

// Las 10 bandas del ecualizador, de -12 a +12 dB. Arrastra; doble clic la regresa a 0. Con Tab, flechas arriba y abajo.
Item {
    id: bandas
    property var curva: []
    property string etiqueta: "Bandas"
    property string palabras: "ecualizador equalizer eq graves agudos bajos bass treble"
    property bool disponible: true
    signal movida(var curva)
    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: 196

    FondoRenglon { anchors.fill: parent; encima: false }
    Row {
        id: fila
        anchors.fill: parent
        anchors.margins: 6
        Repeater {
            model: 10
            Item {
                id: una
                required property int index
                readonly property int valor: bandas.curva[index] ?? 0
                function poner(v) {
                    v = Math.max(-12, Math.min(12, Math.round(v)));
                    if (v === valor) return;
                    const l = bandas.curva.slice();
                    l[index] = v;
                    bandas.movida(l);
                }
                width: fila.width / 10
                height: fila.height
                activeFocusOnTab: true
                Accessible.role: Accessible.Slider
                Accessible.name: Eq.FR[index] + " hercios"
                Keys.onUpPressed: poner(valor + 1)
                Keys.onDownPressed: poner(valor - 1)
                readonly property bool viva: toca.containsMouse || toca.pressed || activeFocus
                Letra { anchors.horizontalCenter: parent.horizontalCenter; y: 2; text: (una.valor > 0 ? "+" : una.valor < 0 ? "−" : "") + Math.abs(una.valor); osu: 14; peso: Font.DemiBold; tono: una.viva ? "#ffffff" : Tema.panel.contenido }
                Rectangle {
                    id: canal
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 24
                    width: 20
                    height: parent.height - 48
                    radius: 5
                    color: Tema.panel.fondo
                    readonly property real recorrido: height - 10
                    property real donde: recorrido * (12 - una.valor) / 24         // arriba del mango
                    Behavior on donde { NumberAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }
                    // De 0 al mango.
                    Rectangle {
                        width: parent.width
                        y: Math.min(canal.donde + 5, canal.height / 2)
                        height: Math.abs(canal.donde + 5 - canal.height / 2)
                        color: Tema.panel.orilla
                    }
                    Rectangle { y: canal.donde; width: parent.width; height: 10; radius: 5; color: una.viva ? Tema.panel.acento : Tema.oscuro(Tema.panel.acento, 0.1); Behavior on color { Cambio {} } }
                }
                Letra { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 2; text: Eq.FR[una.index] >= 1000 ? Eq.FR[una.index] / 1000 + "k" : Eq.FR[una.index]; osu: 13; peso: Font.Medium; tono: Tema.panel.textoTenue }
                MouseArea {
                    id: toca
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    property bool repuesto: false       // tras el doble clic un temblor no la mueve
                    function aValor(y) { return 12 - 24 * (y - canal.y - 5) / canal.recorrido; }
                    onPressed: m => { repuesto = false; una.forceActiveFocus(); una.poner(aValor(m.y)); }
                    onPositionChanged: m => { if (pressed && !repuesto) una.poner(aValor(m.y)); }
                    onDoubleClicked: { repuesto = true; una.poner(0); }
                }
            }
        }
    }
}
