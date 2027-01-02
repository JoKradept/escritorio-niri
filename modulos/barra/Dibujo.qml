import QtQuick
import qs.nucleo

// Un icono que mide lo que su dibujo y no lo que su renglon: la letra de iconos dibuja unos mas grandes que otros.
//   Dibujo { text: "󰄀"; lado: 14 }
Item {
    id: d
    property alias text: pinta.text
    property alias tono: pinta.tono
    property real lado: 14
    readonly property rect r: medida.tightBoundingRect
    readonly property real escala: lado / Math.max(1, r.width, r.height)
    implicitWidth: lado
    implicitHeight: lado
    TextMetrics { id: medida; text: pinta.text; font: pinta.font }
    FontMetrics { id: renglon; font: pinta.font }
    Icono {
        id: pinta
        anchors.centerIn: parent
        scale: d.escala
        transform: Translate {
            x: (medida.advanceWidth / 2 - d.r.x - d.r.width / 2) * d.escala
            y: (renglon.height / 2 - renglon.ascent - d.r.y - d.r.height / 2) * d.escala
        }
    }
}
