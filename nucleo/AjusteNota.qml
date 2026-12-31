import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Texto de apoyo entre los ajustes.
Texto {
    Layout.fillWidth: true
    Layout.leftMargin: 6
    wrapMode: Text.Wrap
    elide: Text.ElideNone
    tipo: "etiqueta"
    tono: Tema.textoSuave
}
