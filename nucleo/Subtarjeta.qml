import QtQuick
import qs.nucleo

// Renglon que sale debajo de una TarjetaImagen, como las dificultades de osu! (PanelBeatmap):
// orilla del tono con un punto, letra de rango, nombre, detalle y una pildora con estrellitas.
// `elegida`: se aclara hacia la derecha con el tono y la orilla brilla.
Item {
    id: sub

    property string texto: ""
    property string detalle: ""             // en chico junto al texto ("mapeado por ...")
    property string rango: ""               // letra en su pildora ("" = sin ella)
    property string icono: ""               // en la pildora de abajo
    property string cifra: ""               // pildora de abajo ("" = sin ella)
    property real parte: 0                  // 0..1: cuantas estrellitas se prenden
    property color tono: Tema.morado
    property bool elegida: false
    readonly property alias encima: area.containsMouse
    readonly property color tonoLetra: tono.hslLightness < 0.52 ? Tema.amarillo : Qt.rgba(0, 0, 0, 0.75)
    signal pulsada

    implicitWidth: 380
    implicitHeight: 45

    Rectangle {     // brillo de la orilla
        anchors.fill: parent
        anchors.margins: -1.5
        radius: 11
        color: Tema.alfa(sub.tono, 0.8)
        opacity: sub.elegida ? 1 : 0
        Behavior on opacity { Fundido {} }
    }
    Rectangle { anchors.fill: parent; radius: 10; color: sub.tono }
    Rectangle {
        id: cuerpo
        x: 13
        width: parent.width - x
        height: parent.height
        radius: 10
        color: Tema.superficie
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.tint(Tema.superficie, Tema.alfa(sub.tono, 0.25)) }
                GradientStop { position: 1; color: Tema.fondoMedio }
            }
        }
        Triangulos {
            anchors.fill: parent
            radio: parent.radius
            semilla: sub.texto
            relleno: false
            tono: Tema.alfa(Qt.lighter(sub.tono, 1.2), 0.3)
            mover: true
        }
        Rectangle {     // la elegida: del tono, y late despacio
            anchors.right: parent.right
            width: parent.width * 0.9
            height: parent.height
            radius: parent.radius
            opacity: sub.elegida ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(sub.elegida ? 100 : 200) } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Tema.alfa(sub.tono, 0) }
                GradientStop { position: 1; color: Tema.alfa(Qt.lighter(sub.tono, 1.25), 0.62) }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Tema.azul
            opacity: area.containsMouse ? 0.1 : 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(area.containsMouse ? 100 : 700); easing.type: Easing.OutQuint } }
        }
    }
    Rectangle {
        x: 2
        anchors.verticalCenter: parent.verticalCenter
        width: 9
        height: 9
        radius: 4.5
        color: "transparent"
        border.width: 1.3
        border.color: sub.tonoLetra
        Rectangle {
            anchors.centerIn: parent
            width: 5
            height: 5
            radius: 2.5
            color: sub.tonoLetra
            scale: late.valor
            Resorte { id: late; meta: area.pressed ? 0.6 : sub.elegida ? 1.2 : 1; tipo: "vivo" }
        }
    }
    Rectangle {
        id: letra
        visible: sub.rango !== ""
        x: 21
        anchors.verticalCenter: parent.verticalCenter
        width: 31
        height: 16
        radius: 8
        color: Tema.rangos[sub.rango] ?? Tema.superficie2
        Text { anchors.centerIn: parent; text: sub.rango === "X" ? "SS" : sub.rango; font.family: Tema.fuenteRango; font.pixelSize: 11; color: Qt.darker(letra.color, 3.4) }
    }
    Column {
        x: sub.rango !== "" ? 57 : 21
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Row {
            spacing: 4
            Letra { text: sub.texto; osu: 16; peso: Font.DemiBold; width: Math.min(implicitWidth, sub.width * 0.6) }
            Letra { anchors.baseline: parent.children[0].baseline; text: sub.detalle; osu: 14; peso: Font.DemiBold; tono: Tema.contenido }
        }
        Row {
            visible: sub.cifra !== ""
            spacing: 4
            Insignia { recta: true; height: 13; texto: sub.cifra; icono: sub.icono; tono: sub.tono; tonoTexto: sub.tonoLetra }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Repeater {
                    model: 10
                    Text {
                        required property int index
                        readonly property bool llena: index < Math.round(sub.parte * 10)
                        text: "★"
                        width: 8
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 9
                        scale: llena ? 1 : 0.4
                        color: sub.elegida ? Qt.lighter(sub.tono, 1.35) : sub.tono
                        opacity: llena ? 1 : 0.7
                    }
                }
            }
        }
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: sub.pulsada()
    }
}
