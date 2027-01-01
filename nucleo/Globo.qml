import QtQuick
import Quickshell
import qs.nucleo

// Globo de ayuda (OsuTooltip): cajita oscura con texto. Sale a los 220 ms y se va a los 150.
// Se pone dentro de lo que explica:  Globo { texto: "..."; visible: area.containsMouse }
// Se centra bajo su padre (o arriba con `arriba: true`); `x` se puede fijar a mano.
// Es una ventanita aparte (PopupWindow): nunca la corta la orilla de la ventana donde esta (una barra
// baja, una ventanita chica) ni la tapa nada. Si no cabe en la pantalla, niri la desliza o la voltea.
// No recibe el raton: el cursor pasa a lo de abajo y el globo no parpadea.
// La ventanita (GloboCapa) se arma la primera vez que sale: hay un globo por boton y casi ninguno se llega a ver.
Item {
    id: globo

    property string texto: ""
    property bool arriba: false
    property bool rodar: false      // los digitos ruedan al cambiar (Contador)

    readonly property var capa: carga.item
    width: (capa?.ancho ?? 0) + 10
    height: (capa?.alto ?? 0) + 8
    x: parent ? (parent.width - width) / 2 : 0
    y: arriba ? -height - 6 : (parent ? parent.height + 6 : 0)

    readonly property bool mostrar: globo.visible && globo.texto !== ""
    // Un turno despues: al crearse, `visible` todavia no tiene su valor.
    onMostrarChanged: if (mostrar && !carga.active) Qt.callLater(globo.armar)
    function armar() { if (mostrar) carga.active = true; }
    LazyLoader { id: carga; GloboCapa { de: globo } }
}
