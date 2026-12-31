import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Recuadro de color solido con una explicacion, como los de la configuracion de osu!: morado
// apagado para informar, `alerta` en amarillo. Entra y sale con `mostrar`. Lleva controles
// debajo del texto si se le ponen.
Item {
    id: nota

    property string texto: ""
    property bool alerta: false
    property bool mostrar: true
    property color tono: alerta ? Tema.amarillo : Tema.girar("#453d5c")
    default property alias contenido: controles.data
    readonly property real alto: columna.implicitHeight + 24
    readonly property real lugar: Math.min(1, esta.lugar)

    Layout.fillWidth: true
    implicitWidth: 300
    implicitHeight: alto * lugar
    visible: esta.viva
    opacity: esta.opacidad
    enabled: mostrar
    transform: Translate { x: esta.corrida }
    Presencia { id: esta; mostrar: nota.mostrar }

    Rectangle {
        width: parent.width
        height: nota.alto
        radius: Tema.radioForma
        color: nota.tono
    }
    ColumnLayout {
        id: columna
        x: 14
        y: 12
        width: parent.width - 28
        spacing: 10
        Texto {
            Layout.fillWidth: true
            text: nota.texto
            tipo: "control"
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            font.weight: nota.alerta ? Font.Bold : Font.Medium
            tono: Tema.sobre(nota.tono)
        }
        RowLayout { id: controles; visible: children.length > 0; Layout.fillWidth: true; spacing: 10 }
    }
}
