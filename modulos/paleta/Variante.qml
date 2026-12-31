import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.nucleo

// Variante con su nombre chiquito debajo (dentro de una Muestra, lado a lado en una Row).
Column {
    id: variante
    property string nombre: ""
    default property alias contenido: lugar.data
    spacing: 3
    Item { id: lugar; width: childrenRect.width; height: childrenRect.height }
    Texto { text: variante.nombre; tipo: "detalle" }
}
