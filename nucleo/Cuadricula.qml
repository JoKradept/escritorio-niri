import QtQuick
import QtQuick.Layouts

// Baldosas de dos en dos, todas del mismo ancho, en un Cajon.
GridLayout {
    Layout.fillWidth: true
    columns: 2
    uniformCellWidths: true
    columnSpacing: 8
    rowSpacing: 8
}
