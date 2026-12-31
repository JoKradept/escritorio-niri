import QtQuick
import qs.nucleo

// Un cuadro del monitor: nombre, valor, un dato chico y sus ultimos 10 minutos en barras.
// Con `valores` (de 0 a 1), la grafica de barras; con `pares` ([a, b]), el histograma de dos series.
// Con `lleno` (0 a 1), casillas que se llenan: el espacio del disco no necesita historial.
Item {
    id: medida
    property string titulo: ""
    property string valor: "—"
    property string extra: ""
    property var valores: []
    property var pares: []
    property real lleno: -1
    property real minimoTope: 0
    property color tono: Tema.rosa
    property color tono2: Tema.naranja
    property var rotulo: null

    property int alto: 38
    height: 33 + alto
    Letra { text: medida.titulo; osu: 13; peso: Font.Bold; tono: Tema.contenido }
    Letra { anchors.right: parent.right; text: medida.extra; osu: 13; peso: Font.Medium; tono: Tema.textoSuave }
    Letra { y: 13; width: parent.width; text: medida.valor; osu: 17; peso: Font.DemiBold }
    Loader {
        y: 33
        width: parent.width
        height: medida.alto
        sourceComponent: medida.lleno >= 0 ? casillas : medida.pares.length > 0 ? dos : una
    }
    Component {
        id: casillas
        Row {
            id: fila
            spacing: 2
            Repeater {
                model: 20
                Rectangle {
                    required property int index
                    width: (fila.width - 19 * fila.spacing) / 20
                    height: fila.height
                    radius: 2
                    readonly property real parte: Math.max(0, Math.min(1, medida.lleno * 20 - index))
                    color: Qt.tint(Tema.alfa(Tema.texto, 0.08), Tema.alfa(medida.tono, parte))
                }
            }
        }
    }
    Component {
        id: una
        BarraSegmentada {
            valores: medida.valores
            cantidad: 30
            tope: 1
            animar: false
            grosor: 2
            separacion: 1
            desde: Qt.darker(medida.tono, 1.9)
            hasta: medida.tono
            rotulo: medida.rotulo
        }
    }
    Component {
        id: dos
        Histograma {
            datos: medida.pares
            separacion: 1
            anchoBarra: (width - (datos.length - 1) * separacion) / Math.max(1, datos.length)
            minimoTope: medida.minimoTope
            tonoA: medida.tono
            tonoB: medida.tono2
            rotulo: medida.rotulo
        }
    }
}
