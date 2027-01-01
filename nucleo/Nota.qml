import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Recuadro con una explicacion (SettingsNote de osu!): morado apagado para informar, `alerta` en amarillo.
// Entra y sale con `mostrar`. Lleva controles debajo del texto si se le ponen.
Item {
    id: nota

    property string texto: ""
    property bool alerta: false
    property bool mostrar: true
    default property alias contenido: controles.data

    Layout.fillWidth: true
    implicitWidth: 300
    implicitHeight: mostrar ? columna.implicitHeight + 16 : 0
    Behavior on implicitHeight { enabled: nota.visible; NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
    opacity: mostrar ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutQuint } }
    visible: opacity > 0 && texto !== ""
    enabled: mostrar
    clip: !mostrar

    Rectangle { anchors.fill: parent; radius: 5; color: nota.alerta ? Tema.amarillo : Tema.panel.oscuro2 }
    ColumnLayout {
        id: columna
        x: 8
        y: 8
        width: parent.width - 16
        spacing: 8
        Letra {
            Layout.fillWidth: true
            text: nota.texto
            textFormat: Text.PlainText
            osu: 14
            peso: Font.Bold
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            tono: nota.alerta ? Tema.panel.fondo : Tema.panel.contenido
        }
        RowLayout { id: controles; visible: children.length > 0; Layout.fillWidth: true; spacing: 8 }
    }
}
