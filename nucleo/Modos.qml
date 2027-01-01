import QtQuick
import qs.nucleo

// El selector de modos de la barra de osu! (ToolbarRulesetSelector.cs).
//   Modos { lista: [{ v: "", i: "󰻂", t: "Todas" }]; activo: ""; onElegido: v => ... }
// Los que llevan `recogido: true` solo se ven con el raton: salen al ponerlo sobre el primero y se guardan
// al salir. El activo se ve siempre.
Item {
    id: modos
    property var lista: []
    property string activo: ""
    property bool desplegado: false
    signal elegido(string v)
    function seVe(m) { return !m.recogido || desplegado || m.v === activo; }

    implicitWidth: fila.width
    implicitHeight: 40
    FondoModos { anchors.fill: parent }
    HoverHandler { onHoveredChanged: hovered ? recoge.stop() : recoge.restart() }
    Timer { id: recoge; interval: 350; onTriggered: modos.desplegado = false }
    Row {
        id: fila
        Repeater {
            model: modos.lista
            Item {
                id: lugar
                required property var modelData
                required property int index
                width: 40 * Math.max(0, ancho.valor)
                height: 40
                visible: width > 1
                Resorte { id: ancho; meta: modos.seVe(lugar.modelData) ? 1 : 0; respuesta: 0.25; freno: 1 }
                BotonArriba {
                    opacity: Math.max(0, Math.min(1, ancho.valor))
                    icono: lugar.modelData.i
                    texto: lugar.modelData.t.toLowerCase()
                    modo: true
                    tono: "#00ffaa"
                    activo: modos.activo === lugar.modelData.v
                    onEncimaChanged: if (encima && lugar.index === 0) modos.desplegado = true
                    onPulsado: modos.elegido(lugar.modelData.v)
                }
            }
        }
    }
    RayaModo {
        readonly property int cual: modos.lista.findIndex(m => m.v === modos.activo)
        visible: cual >= 0
        centro: 40 * modos.lista.slice(0, Math.max(0, cual)).filter(m => modos.seVe(m)).length + 20
    }
}
