import QtQuick
import qs.nucleo

// Barra que flota sobre la captura. Se arrastra de la orilla o de un hueco; `suelta` dice cuanto se movio.
Rectangle {
    id: barra
    default property alias contenido: fila.data
    property point suelta: Qt.point(0, 0)
    property real enX: 0
    property real enY: 0
    property bool mostrar: true
    x: Math.round(Math.max(4, Math.min(parent.width - width - 4, enX + suelta.x)))
    y: Math.round(Math.max(4, Math.min(parent.height - height - 4, enY + suelta.y)))
    width: fila.implicitWidth + 10
    height: fila.implicitHeight + 10
    radius: 9
    color: Tema.alfa(Tema.fondoMedio, 0.97)
    border.width: 1
    border.color: Tema.superficie
    opacity: mostrar ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(140); easing.type: Easing.OutCubic } }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property point toma
        onPressed: m => { const g = mapToItem(barra.parent, m.x, m.y); toma = Qt.point(g.x - barra.suelta.x, g.y - barra.suelta.y); }
        onPositionChanged: m => { if (pressed) { const g = mapToItem(barra.parent, m.x, m.y); barra.suelta = Qt.point(g.x - toma.x, g.y - toma.y); } }
        onWheel: w => w.accepted = true
    }
    Row { id: fila; x: 5; y: 5; spacing: 2 }
}
