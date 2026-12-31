import QtQuick
import qs.nucleo

// El selector de modos de la barra de osu!: iconos sobre un tramo mas oscuro.
//   Modos { lista: [{ v: "", i: "󰻂", t: "Todas" }]; activo: ""; onElegido: v => ... }
Item {
    id: modos
    property var lista: []
    property string activo: ""
    signal elegido(string v)

    implicitWidth: fila.width + 16
    implicitHeight: 42
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28) }
    Row {
        id: fila
        x: 8
        Repeater {
            model: modos.lista
            BotonArriba {
                required property var modelData
                icono: modelData.i
                texto: modelData.t.toLowerCase()
                conRaya: true
                tono: "#00ffaa"
                activo: modos.activo === modelData.v
                onPulsado: modos.elegido(modelData.v)
            }
        }
    }
}
