import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Menu que sale arriba de su boton. opciones: [{ i: icono, t: texto, d: detalle, si: marcada, sw: es interruptor, linea: true, hacer }]
BotonCaptura {
    id: menu
    property var cap
    property string nombre: ""
    property var opciones: []
    property bool abajo: false
    readonly property bool abierto: cap.menu === nombre
    conFlecha: true
    marcado: abierto
    ayuda: ""
    onPulsado: cap.menu = abierto ? "" : nombre

    Rectangle {
        visible: menu.abierto
        anchors.right: parent.right
        y: menu.abajo ? parent.height + 8 : -height - 8
        width: 290
        height: lista.implicitHeight + 12
        radius: 9
        color: Tema.fondoMedio
        border.width: 1
        border.color: Tema.superficie
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true }
        ColumnLayout {
            id: lista
            x: 6; y: 6
            width: parent.width - 12
            spacing: 1
            Repeater {
                model: menu.opciones
                Item {
                    id: op
                    required property var modelData
                    readonly property bool titulo: modelData.titulo !== undefined
                    readonly property bool paso: modelData.paso !== undefined
                    Layout.fillWidth: true
                    implicitHeight: titulo ? 28 : modelData.d ? 44 : 36
                    Letra { visible: op.titulo; x: 10; anchors.verticalCenter: parent.verticalCenter; text: op.modelData.titulo ?? ""; osu: 14; peso: Font.Bold; tono: Tema.textoTenue }
                    Rectangle { visible: !op.titulo; anchors.fill: parent; radius: 6; color: Tema.alfa("#ffffff", z.containsMouse ? 0.09 : 0); Behavior on color { Tinte {} } }
                    Icono { visible: !op.titulo; x: 10; anchors.verticalCenter: parent.verticalCenter; text: op.modelData.i ?? ""; tono: op.modelData.si ? Tema.acento : Tema.textoSuave }
                    Column {
                        visible: !op.titulo
                        x: 40
                        width: parent.width - 48 - (op.modelData.sw ? 46 : op.paso ? 110 : 0)
                        anchors.verticalCenter: parent.verticalCenter
                        Letra { width: parent.width; text: op.modelData.t ?? ""; osu: 16; peso: Font.DemiBold; elide: Text.ElideRight }
                        Letra { visible: text !== ""; width: parent.width; text: op.modelData.d ?? ""; osu: 13; tono: Tema.textoTenue; elide: Text.ElideRight }
                    }
                    MouseArea { id: z; anchors.fill: parent; enabled: !op.titulo && !op.paso; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!op.modelData.sw) menu.cap.menu = ""; op.modelData.hacer(); } }
                    Interruptor { visible: op.modelData.sw === true; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; pildora: true; activo: op.modelData.si ?? false; onCambiado: op.modelData.hacer() }
                    PasoCaptura { visible: op.paso; anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; minimo: 0; maximo: 60; unidad: " s"; valor: op.modelData.paso ?? 0; onCambiado: v => op.modelData.hacer(v) }
                }
            }
        }
    }
}
