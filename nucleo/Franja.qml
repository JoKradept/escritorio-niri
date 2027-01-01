import QtQuick
import qs.nucleo

// Opciones pegadas, todas del mismo ancho: solo una elegida.
//   Franja { opciones: [{ valor: 1, icono: "󰂚", texto: "Normal", ayuda: "..." }]; valor: 1; onElegido: v => ... }
Rectangle {
    id: franja
    property var opciones: []
    property var valor
    signal elegido(var valor)

    readonly property real inclinacion: 0
    readonly property real radio: 7
    implicitHeight: 36
    radius: radio
    color: Tema.panel.fondo
    Row {
        anchors.fill: parent
        Repeater {
            model: franja.opciones
            Rectangle {
                id: opcion
                required property var modelData
                readonly property bool suya: modelData.valor === franja.valor
                width: franja.width / franja.opciones.length
                height: franja.height
                radius: franja.radio
                color: suya ? "#6b3df5" : Tema.alfa(Tema.texto, toca.containsMouse ? 0.08 : 0)
                Behavior on color { Tinte {} }
                Row {
                    anchors.centerIn: parent
                    spacing: 5
                    Icono { anchors.verticalCenter: parent.verticalCenter; text: opcion.modelData.icono; tam: "chico"; tono: letrero.tono }
                    Letra { id: letrero; anchors.verticalCenter: parent.verticalCenter; text: opcion.modelData.texto; osu: 13; peso: Font.Bold; tono: opcion.suya ? "#ffffff" : Tema.panel.contenido }
                }
                Suena { target: toca; tipo: "tabselect" }
                MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!opcion.suya) franja.elegido(opcion.modelData.valor) }
                Globo { visible: toca.containsMouse && texto !== ""; texto: opcion.modelData.ayuda ?? "" }
            }
        }
    }
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, franja, null, d => franja.elegido(Tema.vecino(franja.opciones, franja.valor, d)))
    Enfoque {}
}
