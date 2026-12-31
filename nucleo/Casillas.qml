import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Pocas opciones a la vista, en bloques grandes separados, como 0° 90° 180° 270° en osu!.
// opciones: [{ valor, texto }]     `etiqueta` arriba (y para el buscador de Lateral).
ColumnLayout {
    id: casillas

    property string etiqueta: ""
    property var opciones: []
    property var valor
    property color tono: Tema.girar("#3399cc")
    signal elegido(var valor)

    Layout.fillWidth: true
    spacing: 6

    Texto { visible: casillas.etiqueta !== ""; Layout.leftMargin: 6; text: casillas.etiqueta; tipo: "control" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: casillas.opciones
            Item {
                id: casilla
                required property var modelData
                readonly property bool elegida: modelData.valor === casillas.valor
                Layout.fillWidth: true
                Layout.preferredWidth: 1            // todas iguales
                implicitHeight: 46
                Apriete { id: efecto; objetivo: casilla; presionado: area.pressed }
                onElegidaChanged: if (elegida) efecto.brincar()

                Lamina {
                    anchors.fill: parent
                    semilla: casilla.modelData.texto
                    tono: casilla.elegida ? casillas.tono : Tema.superficie2
                    color: area.containsMouse ? Qt.lighter(tono, 1.15) : tono
                    fuerza: casilla.elegida ? 0.5 : 0.35
                    Behavior on color { Tinte {} }
                }
                Texto {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit        // se encoge un poco antes que cortarse
                    minimumPixelSize: 10
                    text: casilla.modelData.texto
                    tipo: "control"
                    font.weight: Font.Bold
                    tono: "#ffffff"
                }
                Suena { target: area; tipo: "tabselect" }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!casilla.elegida) casillas.elegido(casilla.modelData.valor)
                }
            }
        }
    }
}
