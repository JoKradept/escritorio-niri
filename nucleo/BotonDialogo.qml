import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Boton de los dialogos (PopupDialogButton de osu!): inclinado, al 80 % del ancho; con el raton crece al 90 %,
// separa las letras y prende una luz a los lados.
Item {
    id: boton

    property string texto: ""
    property color tono: "#ff66aa"
    property bool habilitado: true
    property string sonido: "button"        // ver Suena
    readonly property bool encima: habilitado && (area.containsMouse || activeFocus)
    readonly property color vivo: habilitado ? tono : Tema.oscuro(tono, 0.8)
    signal pulsado

    Layout.fillWidth: true
    implicitWidth: 400
    implicitHeight: 50

    property real ancho: 0.8
    property real luz: 0
    property real aire: 0                   // separacion de las letras, 0..1
    function mover(a, ms, curva) { crece.stop(); crece.to = a; crece.duration = Movimiento.ms(ms); crece.easing.type = curva; crece.start(); }
    NumberAnimation { id: crece; target: boton; property: "ancho" }
    Behavior on luz { NumberAnimation { duration: Movimiento.ms(boton.encima ? 400 : 200); easing.type: Easing.OutQuint } }
    Behavior on aire { NumberAnimation { duration: Movimiento.ms(boton.encima ? 400 : 200); easing.type: Easing.OutQuint } }
    onEncimaChanged: { luz = aire = encima ? 1 : 0; mover(encima ? 0.9 : 0.8, encima ? 400 : 200, Easing.OutQuint); }

    Item {
        anchors.centerIn: parent
        width: parent.width * (boton.ancho + 0.07)
        height: parent.height
        opacity: boton.luz
        visible: opacity > 0
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -Tema.inclinacion, 0, Tema.inclinacion * boton.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Tema.alfa(boton.vivo, 0) }
                GradientStop { position: 0.125; color: boton.vivo }
                GradientStop { position: 0.875; color: boton.vivo }
                GradientStop { position: 1; color: Tema.alfa(boton.vivo, 0) }
            }
        }
    }
    Forma {
        anchors.centerIn: parent
        width: parent.width * boton.ancho
        height: parent.height
        radius: 5
        color: boton.vivo
        Triangulos { anchors.fill: parent; radio: 5; sesgo: Tema.inclinacion; semilla: boton.texto; relleno: false; cantidad: 9; tono: Tema.alfa("#ffffff", 0.15); mover: true }
        Rectangle { id: destello; anchors.fill: parent; radius: 5; color: "#ffffff"; opacity: 0; NumberAnimation on opacity { id: apaga; running: false; from: 0.05; to: 0; duration: 100 } }
    }
    Letra {
        anchors.centerIn: parent
        text: boton.texto
        osu: 18
        peso: Font.Black
        tono: "#ffffff"
        font.letterSpacing: 1.4 * boton.aire
        scale: 1 + 0.02 * boton.aire
    }
    Suena { target: area; tipo: boton.sonido }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: boton.habilitado
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: boton.mover(0.882, 800, Easing.OutQuad)
        onReleased: boton.mover(containsMouse ? 0.9 : 0.8, 200, Easing.InQuad)
        onClicked: { apaga.restart(); boton.pulsado(); }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa. Se marca igual que con el raton.
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { if (boton.habilitado) boton.pulsado(); })
}
