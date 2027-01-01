import QtQuick
import Quickshell
import qs.nucleo

// Espacios de trabajo de una pantalla, como el selector de modos de juego de osu!: el numero sobre
// un tramo oscuro y una raya blanca que se desliza al activo. Los puntitos son sus ventanas. Clic: ir ahi.
Item {
    id: espacios

    property var niri
    property string salida: ""
    readonly property var lista: niri ? niri.espaciosDe(salida) : []
    readonly property int activo: lista.findIndex(e => e.is_active)
    readonly property int ancho: 40

    implicitWidth: Math.max(1, lista.length) * ancho
    implicitHeight: 40

    FondoModos { anchors.fill: parent }

    Repeater {
        model: ScriptModel { values: espacios.lista; objectProp: "id" }
        Item {
            id: uno
            required property var modelData
            required property int index
            // ScriptModel no cambia modelData al mover una fila: el dato vivo esta en la lista.
            readonly property var dato: espacios.lista.find(e => e.id === modelData.id) ?? modelData
            readonly property bool esActivo: dato.is_active
            readonly property int cuantas: espacios.niri.ventanasDe(dato.id).length
            x: index * espacios.ancho
            width: espacios.ancho
            height: espacios.height

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                anchors.bottomMargin: 5
                radius: 6
                color: Qt.rgba(1, 1, 1, 0.24)
                opacity: zona.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
            }
            Letra {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -3
                text: uno.dato.name || String(uno.dato.idx)
                osu: 20
                peso: uno.esActivo ? Font.Bold : Font.Medium
                tono: uno.esActivo ? "#00ffaa" : "#ffffff"
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height / 2 + 7
                spacing: 3
                Repeater {
                    model: Math.min(uno.cuantas, 4)
                    Rectangle {
                        width: 3; height: 3; radius: 1.5
                        color: uno.esActivo ? "#00ffaa" : Tema.textoTenue
                    }
                }
            }
            Suena { target: zona }
            MouseArea {
                id: zona
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: espacios.niri.enfocarEspacio(uno.dato)
            }
        }
    }

    RayaModo { visible: espacios.activo >= 0; centro: (Math.max(0, espacios.activo) + 0.5) * espacios.ancho }
}
