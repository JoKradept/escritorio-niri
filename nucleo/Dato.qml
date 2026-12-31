import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Dato con etiqueta estilo osu! ("Circulos / 690"): linea del tono arriba, etiqueta
// pequena y el valor debajo. `fraccion` (0..1, opcional) llena la linea como medidor.
ColumnLayout {
    id: dato

    property string etiqueta: ""
    property string valor: ""
    property color tono: Tema.textoTenue
    property real fraccion: -1

    readonly property real vista: Math.max(0, llena.valor)
    Resorte { id: llena; inicio: 0; meta: Math.max(0, Math.min(1, dato.fraccion)); tipo: "largo" }

    spacing: 4

    Item {
        Layout.fillWidth: true
        implicitHeight: 2
        Rectangle {
            anchors.fill: parent
            radius: 1
            color: dato.fraccion >= 0 ? Tema.superficie2 : dato.tono
        }
        Rectangle {
            visible: dato.fraccion >= 0
            height: parent.height
            radius: 1
            width: parent.width * dato.vista
            color: dato.tono
        }
    }
    Texto {
        Layout.fillWidth: true
        text: dato.etiqueta
        tipo: "control"
        tono: Tema.texto
    }
    Texto {
        Layout.fillWidth: true
        text: dato.valor
        tipo: "opcion"
        font.weight: Font.Normal
        tono: Tema.texto
    }
}
