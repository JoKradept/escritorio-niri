import QtQuick
import qs.nucleo

// El selector de modos de la barra de osu!: iconos sobre un tramo mas oscuro.
//   Modos { lista: [{ v: "", i: "󰻂", t: "Todas" }]; activo: ""; onElegido: v => ... }
// Los que llevan `recogido: true` solo se ven con el raton: salen al ponerlo sobre el primero y se guardan
// al salir. El activo se ve siempre.
Item {
    id: modos
    property var lista: []
    property string activo: ""
    property bool desplegado: false
    signal elegido(string v)

    implicitWidth: fila.width + 16
    implicitHeight: 42
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28) }
    HoverHandler { onHoveredChanged: hovered ? recoge.stop() : recoge.restart() }
    Timer { id: recoge; interval: 350; onTriggered: modos.desplegado = false }
    Row {
        id: fila
        x: 8
        Repeater {
            model: modos.lista
            Item {
                id: lugar
                required property var modelData
                required property int index
                width: 42 * Math.max(0, ancho.valor)
                height: 42
                visible: width > 1
                Resorte { id: ancho; meta: !lugar.modelData.recogido || modos.desplegado || boton.activo ? 1 : 0; respuesta: 0.25; freno: 1 }
                BotonArriba {
                    id: boton
                    opacity: Math.max(0, Math.min(1, ancho.valor))
                    icono: lugar.modelData.i
                    texto: lugar.modelData.t.toLowerCase()
                    conRaya: true
                    tono: "#00ffaa"
                    activo: modos.activo === lugar.modelData.v
                    onEncimaChanged: if (encima && lugar.index === 0) modos.desplegado = true
                    onPulsado: modos.elegido(lugar.modelData.v)
                }
            }
        }
    }
}
