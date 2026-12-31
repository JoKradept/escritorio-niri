import QtQuick
import qs.nucleo

// Muestra de un color en las opciones de un trazo; al pulsarla se abre la paleta.
Item {
    id: muestra
    property var cap
    property string clave: ""               // que color del trazo: "c", "r" o "cl"
    property string nombre: ""
    property bool conNinguno: false
    readonly property string valor: cap.estilo[clave] ?? ""
    readonly property string mio: "color:" + clave
    implicitWidth: 34
    implicitHeight: 34
    Rectangle {
        anchors.centerIn: parent
        width: 24; height: 24; radius: 12
        color: muestra.valor || "transparent"
        border.width: 2
        border.color: toca.containsMouse || muestra.cap.menu === muestra.mio ? Tema.acento : "#ffffff"
        Rectangle { visible: muestra.valor === ""; anchors.centerIn: parent; width: 22; height: 2; rotation: -45; color: Tema.rojo }
    }
    MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: muestra.cap.menu = muestra.cap.menu === muestra.mio ? "" : muestra.mio }
    Globo { visible: toca.containsMouse && muestra.cap.menu === ""; texto: muestra.nombre }

    Rectangle {
        visible: muestra.cap.menu === muestra.mio
        x: Math.max(-140, (parent.width - width) / 2)
        y: parent.height + 8
        width: 212
        height: cosas.implicitHeight + 20
        radius: 9
        color: Tema.fondoMedio
        border.width: 1
        border.color: Tema.superficie
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true }
        Column {
            id: cosas
            x: 10; y: 10
            width: parent.width - 20
            spacing: 8
            Grid {
                columns: 6
                spacing: 6
                Repeater {
                    model: (muestra.conNinguno ? [""] : ["#5c6970"]).concat(["#ff3b30", "#ff9500", "#ffe600", "#34c759", "#66ccff", "#007aff", "#8c66ff", "#ff66ab", "#ffffff", "#8f9ca3", "#000000"])
                    Rectangle {
                        required property string modelData
                        width: 27; height: 27; radius: 6
                        color: modelData || "transparent"
                        border.width: 2
                        border.color: muestra.valor === modelData ? Tema.acento : z.containsMouse ? "#ffffff" : Tema.superficie
                        Rectangle { visible: parent.modelData === ""; anchors.centerIn: parent; width: 26; height: 2; rotation: -45; color: Tema.rojo }
                        MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { muestra.cap.estilizar(muestra.clave, parent.modelData); muestra.cap.menu = ""; } }
                    }
                }
            }
            CampoCaptura {
                width: parent.width
                texto: muestra.valor
                pista: "#rrggbb"
                onAceptado: t => { if (/^#[0-9a-f]{6}$/i.test(t)) { muestra.cap.estilizar(muestra.clave, t.toLowerCase()); muestra.cap.menu = ""; } }
            }
        }
    }
}
