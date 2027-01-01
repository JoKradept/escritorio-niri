import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Baldosas de dos en dos, todas del mismo ancho, en un Cajon. Si una aparece o se va, las demas se recorren.
Grid {
    id: cuadricula
    readonly property real celda: (width - columnSpacing) / 2
    property bool naciendo: true
    Timer { interval: 400; running: true; onTriggered: cuadricula.naciendo = false }
    Layout.fillWidth: true
    Layout.preferredHeight: alto.valor
    Resorte { id: alto; meta: cuadricula.implicitHeight; dura: 300; animar: !cuadricula.naciendo }
    columns: 2
    columnSpacing: 8
    rowSpacing: 8
    move: Transition { enabled: !cuadricula.naciendo; NumberAnimation { properties: "x,y"; duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
    add: Transition { enabled: !cuadricula.naciendo; NumberAnimation { property: "scale"; from: 0.8; to: 1; duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
}
