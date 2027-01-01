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
    readonly property int ancho: 42

    implicitWidth: Math.max(1, lista.length) * ancho + 16
    implicitHeight: 42

    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28) }

    Resorte { id: raya; meta: Math.max(0, espacios.activo) * espacios.ancho; tipo: "vivo" }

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
            x: 8 + index * espacios.ancho
            width: espacios.ancho
            height: espacios.height

            Rectangle {
                anchors.fill: parent
                radius: Tema.radioForma
                color: Tema.alfa(Tema.texto, zona.pressed ? 0.16 : zona.containsMouse ? 0.1 : uno.esActivo ? 0.05 : 0)
                Behavior on color { Tinte {} }
            }
            Letra {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -3 + (zona.containsMouse && !uno.esActivo ? 2 : 0)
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

    // La raya del activo, la misma de BotonBarra.
    Rectangle {
        visible: espacios.activo >= 0
        x: 8 + raya.valor + (espacios.ancho - width) / 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: 24
        height: 3
        radius: 1.5
        color: Tema.texto
    }
}
