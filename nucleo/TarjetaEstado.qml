import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.nucleo

// Lo mas importante de una ventanita, en grande y hasta arriba. `viva: false` la deja gris (apagado, sin conexion).
// Lo que se ponga adentro va debajo del titulo (una barra de volumen, por ejemplo).
Rectangle {
    id: tarjeta
    readonly property Colores tinta: Tema.coloresDe(tarjeta)

    property string icono: ""
    property string imagen: ""              // el icono de una app, en lugar de `icono`
    property string titulo: ""
    property string detalle: ""
    property bool viva: true
    property color tono: "#7a55ee"
    default property alias contenido: abajo.data

    Layout.fillWidth: true
    implicitHeight: alto.valor
    Resorte { id: alto; meta: columna.implicitHeight + 26; dura: 300; animar: tarjeta.asentada }
    property bool asentada: false           // al abrirse no crece
    Timer { interval: 400; running: true; onTriggered: tarjeta.asentada = true }
    radius: 9
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: tarjeta.viva ? Qt.darker(tarjeta.tono, 1.5) : tarjeta.tinta.fondo; Behavior on color { Tinte {} } }
        GradientStop { position: 1; color: tarjeta.viva ? tarjeta.tono : tarjeta.tinta.superficie; Behavior on color { Tinte {} } }
    }
    ColumnLayout {
        id: columna
        x: 14
        y: 13
        width: parent.width - 28
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Icono { visible: tarjeta.imagen === ""; text: tarjeta.icono; tam: "enorme"; tono: "#ffffff" }
            IconImage { visible: tarjeta.imagen !== ""; implicitSize: 40; source: tarjeta.imagen }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Letra { Layout.fillWidth: true; text: tarjeta.titulo; textFormat: Text.PlainText; osu: 20; peso: Font.Bold; tono: "#ffffff"; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.95 }
                Letra { Layout.fillWidth: true; visible: text !== ""; text: tarjeta.detalle; textFormat: Text.PlainText; osu: 14; peso: Font.Medium; tono: tarjeta.viva ? "#efe8ff" : tarjeta.tinta.textoSuave; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            }
        }
        ColumnLayout { id: abajo; visible: children.length > 0; Layout.fillWidth: true; spacing: 8 }
    }
}
