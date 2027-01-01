import QtQuick
import qs.nucleo

// Boton del menu principal de osu! (jugar, editar, salir): bloque inclinado de color dentro de la banda,
// con su icono y su nombre. Con el raton encima o elegido con el teclado se ensancha.
// `cuidado`: corta algo. Pide un segundo clic y mientras tanto dice "¿Seguro?".
Item {
    id: boton

    property string texto: ""
    property string icono: ""
    property color tono: Tema.morado
    property bool cuidado: false
    property bool elegido: false
    property real apertura: 1           // 0..1: se despliega a lo ancho, como al abrir el menu de osu!
    readonly property bool encima: area.containsMouse
    property bool preguntando: false
    signal pulsado

    function pulsar() {
        if (cuidado && !preguntando) { preguntando = true; olvida.restart(); return; }
        preguntando = false;
        pulsado();
    }
    Timer { id: olvida; interval: 4000; onTriggered: boton.preguntando = false }
    onElegidoChanged: if (!elegido) preguntando = false

    implicitWidth: (188 + ancho.valor) * Math.max(0, apertura)
    implicitHeight: 134
    Resorte { id: ancho; meta: area.containsMouse || boton.elegido ? 34 : 0; rebote: 0.6; dura: 500 }

    Forma {
        anchors.fill: parent
        radius: 0
        inclinacion: 0.19
        color: area.pressed ? Qt.lighter(boton.tono, 1.3) : area.containsMouse || boton.elegido ? Qt.lighter(boton.tono, 1.14) : boton.tono
        Behavior on color { Tinte {} }
    }
    Icono {
        id: glifo
        opacity: letrero.opacity
        anchors.horizontalCenter: parent.horizontalCenter
        y: 40 - ancho.valor * 0.2
        text: boton.icono
        font.pixelSize: 42
        tono: "#ffffff"
        Apriete { objetivo: glifo; presionado: area.pressed; minimo: 0.8 }
    }
    Letra {
        id: letrero
        opacity: Math.max(0, Math.min(1, boton.apertura * 2.5 - 1.5))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -8
        y: 98
        text: boton.preguntando ? "¿Seguro?" : boton.texto
        osu: 21
        peso: Font.Bold
        tono: "#ffffff"
    }
    Suena { target: area }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: boton.pulsar() }
}
