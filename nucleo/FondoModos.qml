import QtQuick
import qs.nucleo

// Fondo del selector de modos de osu! (OpaqueBackground de ToolbarButton.cs): gris 30 con triangulos de
// gris 20 a 40, de unos 50 de lado, que suben a unos 25 por segundo.
Rectangle {
    id: fondo
    color: "#1e1e1e"
    Repeater {
        model: [{ semilla: "modos", tono: "#0bffffff" }, { semilla: "oscuros", tono: "#55000000" }]
        Triangulos {
            required property var modelData
            width: fondo.width
            height: fondo.height
            semilla: modelData.semilla
            tono: modelData.tono
            lados: [60, 42, 27]
            varia: 18
            cantidad: Math.max(2, Math.min(40, Math.round(width * 0.067)))
            vuelta: 5000
            mover: true
        }
    }
}
