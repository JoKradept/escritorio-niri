import QtQuick
import qs.nucleo

// Histograma de barras apiladas de dos series sobre una base punteada, como
// "Puntos de fracaso" en osu!. datos: [[serieA, serieB], ...] en valores crudos; se escala
// al mayor total (o a `minimoTope`, si es mas). `rotulo(i)`: lo que dice el globo. Serie A abajo (tonoA), serie B encima (tonoB).
Item {
    id: hist

    property var datos: []
    property color tonoA: Tema.naranja
    property color tonoB: Tema.amarillo
    property real anchoBarra: 3
    property real separacion: 3

    implicitWidth: datos.length * (anchoBarra + separacion)
    implicitHeight: 90

    property real minimoTope: 0
    property var rotulo: null
    readonly property real maximo: {
        let m = minimoTope;
        for (const d of datos) m = Math.max(m, (d[0] || 0) + (d[1] || 0));
        return m || 1;
    }

    // Al aparecer suben en ola. Con el raton se resalta la barra y sale su dato.
    function repetir() { ola.repetir(); }
    Ola { id: ola; cantidad: hist.datos.length }
    readonly property int casilla: {
        if (!zona.containsMouse) return -1;
        const i = Math.floor(zona.mouseX / (anchoBarra + separacion));
        return i >= 0 && i < datos.length ? i : -1;
    }

    Row {
        anchors.bottom: parent.bottom
        spacing: hist.separacion
        Repeater {
            model: hist.datos.length        // no la lista: cada muestra crearia de nuevo las barras
            Item {
                required property int index
                readonly property var modelData: hist.datos[index] ?? [0, 0]
                readonly property real sube: ola.en(index)
                readonly property real a: (modelData[0] || 0) / hist.maximo * sube
                readonly property real b: (modelData[1] || 0) / hist.maximo * sube
                opacity: hist.casilla < 0 || hist.casilla === index ? 1 : 0.4
                Behavior on opacity { Fundido {} }
                readonly property real util: hist.height - hist.anchoBarra - 2
                width: hist.anchoBarra
                height: hist.height

                // Base punteada (siempre)
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: width
                    radius: width / 2
                    color: hist.tonoA
                }
                // Serie A (abajo) y B (encima)
                Rectangle {
                    id: barraA
                    visible: parent.a > 0
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(width, parent.a * parent.util)
                    radius: width / 2
                    color: hist.tonoA
                }
                Rectangle {
                    visible: parent.b > 0
                    anchors.bottom: parent.a > 0 ? barraA.top : parent.bottom
                    width: parent.width
                    height: Math.max(width, parent.b * parent.util)
                    radius: width / 2
                    color: hist.tonoB
                }
            }
        }
    }

    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    Globo {
        readonly property var d: hist.datos[hist.casilla] ?? [0, 0]
        visible: hist.casilla >= 0
        arriba: true
        x: (hist.casilla + 0.5) * (hist.anchoBarra + hist.separacion) - width / 2
        texto: hist.casilla >= 0 && hist.rotulo ? hist.rotulo(hist.casilla) : ((d[0] || 0) + (d[1] || 0)) + ""
    }
}
