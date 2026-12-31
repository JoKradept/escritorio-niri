import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Dos grupos de Rubros lado a lado dentro de un Cajon, con una linea vertical en medio. Si uno no tiene
// nada que mostrar, el otro ocupa todo y no hay linea.
//   Cajon { ancho: cols.dos ? 700 : 360;  Columnas { id: cols; izquierda: [Rubro {}]; derecha: [Rubro {}] } }
Item {
    id: columnas
    property alias izquierda: a.data
    property alias derecha: b.data
    readonly property bool dos: a.implicitHeight > 0 && b.implicitHeight > 0
    readonly property real mitad: (width - 1) / 2

    Layout.fillWidth: true
    implicitHeight: Math.max(a.implicitHeight, b.implicitHeight)

    ColumnLayout { id: a; width: columnas.dos ? columnas.mitad : columnas.width; spacing: 0 }
    Rectangle {
        visible: columnas.dos
        x: columnas.mitad
        y: 8
        width: 1
        height: parent.height - 16
        color: Qt.rgba(1, 1, 1, 0.14)
    }
    ColumnLayout { id: b; x: columnas.dos ? columnas.mitad + 1 : 0; width: a.width; spacing: 0 }
}
