import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Renglon de ajuste como en los paneles dentro del juego de osu!:
//   [↺] Etiqueta ................ [control]      (debajo: false, p. ej. interruptor)
//   [↺] Etiqueta
//       [control a lo ancho]                     (debajo: true, p. ej. deslizador)
// El ↺ solo se ve si `modificado`; su lugar se reserva siempre para alinear las etiquetas.
GridLayout {
    id: fila

    property string etiqueta: ""
    property bool modificado: false
    property bool debajo: false
    default property alias control: ranura.data
    signal restablecido

    Layout.fillWidth: true
    // Con el raton encima queda sobre las filas de abajo (para que el globo del % no quede tapado).
    z: sobre.hovered ? 10 : 0
    HoverHandler { id: sobre }
    columns: 3
    columnSpacing: 7
    rowSpacing: 6

    Restablecer {
        Layout.row: 0
        Layout.column: 0
        Layout.alignment: Qt.AlignVCenter
        activo: fila.modificado
        onPulsado: fila.restablecido()
    }
    Texto {
        Layout.row: 0
        Layout.column: 1
        Layout.fillWidth: true
        text: fila.etiqueta
        tipo: "cuerpo"
        font.pixelSize: 15
        wrapMode: Text.Wrap
        tono: Tema.texto
    }
    RowLayout {
        id: ranura
        Layout.row: fila.debajo ? 1 : 0
        Layout.column: fila.debajo ? 1 : 2
        Layout.columnSpan: fila.debajo ? 2 : 1
        Layout.fillWidth: fila.debajo
        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
    }
}
