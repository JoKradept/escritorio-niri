import QtQuick
import qs.nucleo

// Encabezado plegable del carrusel de osu! (los grupos A, B, C...): oscuro, con triangulos,
// franja de color a la izquierda y cuantos hay en una pildora negra. `abierta`: la franja se
// ensancha con una flecha y el fondo toma el tono.
Item {
    id: grupo

    property string titulo: ""
    property int cuantos: 0
    property color tono: Tema.azul
    property bool abierta: false
    property real margenDerecho: 20         // lugar libre a la derecha de la pildora
    readonly property bool encima: area.containsMouse
    signal pulsada

    implicitWidth: 420
    implicitHeight: 45

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: grupo.tono
        Icono {
            x: (franja.ancho - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅀"
            tono: Tema.textoSobreColor
            opacity: grupo.abierta ? 1 : 0
            rotation: gira.valor
            Resorte { id: gira; meta: grupo.abierta ? 0 : -90; tipo: "vivo" }
            Behavior on opacity { Fundido {} }
        }
    }
    Rectangle {
        id: franja
        readonly property real ancho: Math.max(3, abre.valor)
        Resorte { id: abre; meta: grupo.abierta ? 26 : area.pressed ? 14 : area.containsMouse ? 10 : 6; tipo: "vivo" }
        x: ancho
        width: parent.width - x
        height: parent.height
        radius: 10
        color: Tema.fondo

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Tema.alfa(grupo.tono, 0.5) }
                GradientStop { position: 1; color: Tema.alfa(grupo.tono, 0.15) }
            }
            opacity: grupo.abierta ? 1 : area.containsMouse ? 0.35 : 0
            Behavior on opacity { Fundido {} }
        }
        Triangulos {
            anchors.fill: parent
            radio: parent.radius
            semilla: grupo.titulo
            relleno: false
            tono: Tema.alfa(grupo.abierta ? grupo.tono : Tema.texto, grupo.abierta ? 0.4 : 0.1)
            mover: true                 // siempre, como en osu!; fuera de la vista se detienen
        }
        Letra {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: pildora.x - x - 10
            text: grupo.titulo
            osu: 18
            peso: Font.Bold
        }
        Rectangle {
            id: pildora
            anchors.right: parent.right
            anchors.rightMargin: grupo.margenDerecho
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(50, numero.implicitWidth + 24)
            height: 15
            radius: 7.5
            color: Qt.rgba(0, 0, 0, 0.7)
            Texto { id: numero; anchors.centerIn: parent; text: grupo.cuantos; tipo: "mini"; font.weight: Font.Black; tono: "#ffffff" }
        }
        Suena { target: area }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: grupo.pulsada()
        }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, grupo, () => { grupo.pulsada(); })
    Enfoque {}
}
