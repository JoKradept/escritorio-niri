import QtQuick
import qs.nucleo

// Encabezado de grupo del carrusel, como PanelGroup de osu!: orilla de color a la izquierda que se abre
// con una flecha, nombre y cuantos lleva.
PanelCarrusel {
    id: grupo

    property string titulo: ""
    property int cuantos: 0
    property color tono: Tema.azul
    property bool abierta: false
    property real margenDerecho: 20         // lugar libre a la derecha de la pildora

    implicitHeight: 54
    activa: abierta
    pestana: abierta ? 20 : 5
    Behavior on pestana { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
    lomo: tono
    orilla: tono
    brillo: tono
    compas: 2
    desde: Tema.fondo
    hasta: Tema.fondo
    tinte: Tema.alfa(tono, abierta ? 0.4 : 0)
    tinteAncho: 0.5
    semilla: titulo
    triCuantos: 1.2
    triTono: abierta ? Tema.alfa(tono, 0.25) : Tema.fondoAlto

    Icono {
        x: (grupo.pestana - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        text: "󰅀"
        tono: Tema.superficie
        opacity: grupo.abierta ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
    }
    LetraSombra {
        x: grupo.pestana + 10
        anchors.verticalCenter: parent.verticalCenter
        width: pildora.x - x - 10
        text: grupo.titulo
        osu: 18
        peso: Font.Bold
        font.letterSpacing: -0.5
    }
    Rectangle {
        id: pildora
        anchors.right: parent.right
        anchors.rightMargin: grupo.margenDerecho
        anchors.verticalCenter: parent.verticalCenter
        width: 50
        height: 14
        radius: 7
        color: Qt.rgba(0, 0, 0, 0.7)
        LetraSombra { anchors.centerIn: parent; text: grupo.cuantos; osu: 14; peso: Font.Black; tono: "#ffffff" }
    }
}
