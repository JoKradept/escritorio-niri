import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de formulario: etiqueta a la izquierda (ancho fijo) y controles a la derecha.
RowLayout {
    id: campo

    property string etiqueta: ""
    default property alias contenido: controles.data

    Layout.fillWidth: true
    spacing: 16

    Texto {
        Layout.preferredWidth: Tema.anchoEtiqueta
        text: campo.etiqueta
        tipo: "etiqueta"
    }
    RowLayout {
        id: controles
        Layout.fillWidth: true
        spacing: 10
    }
}
