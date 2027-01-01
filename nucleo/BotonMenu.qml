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
        luz.opacity = 0.9;
        luz.ir(0, 800, Easing.OutExpo);
        pulsado();
    }
    Timer { id: olvida; interval: 4000; onTriggered: boton.preguntando = false }
    onElegidoChanged: if (!elegido) preguntando = false

    implicitWidth: (188 + ancho.valor) * Math.max(0, apertura)
    implicitHeight: 134
    readonly property bool vivo: area.containsMouse || elegido
    QtObject {
        id: ancho                       // senalado, mide la mitad mas
        property real valor: boton.vivo ? 94 : 0
        Behavior on valor { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutElastic } }
    }

    Forma {
        anchors.fill: parent
        radius: 0
        inclinacion: 0.19
        color: boton.tono
    }
    Forma {
        id: luz
        anchors.fill: parent
        radius: 0
        inclinacion: 0.19
        color: "#ffffff"
        opacity: 0
        function ir(a, ms, curva) { va.stop(); va.to = a; va.duration = Movimiento.ms(ms); va.easing.type = curva; va.start(); }
        NumberAnimation { id: va; target: luz; property: "opacity" }
    }
    Icono {
        id: glifo
        opacity: letrero.opacity
        anchors.horizontalCenter: parent.horizontalCenter
        y: 40
        text: boton.icono
        font.pixelSize: 42
        tono: "#ffffff"
        property real giro: 0
        property real sube: 0
        property real ancho: 1
        property real alto: 1
        transform: [
            Scale { origin.x: glifo.width / 2; origin.y: glifo.height / 2; xScale: glifo.ancho; yScale: glifo.alto },
            Rotation { origin.x: glifo.width / 2; origin.y: glifo.height / 2; angle: glifo.giro },
            Translate { y: glifo.sube }
        ]
        // Senalado, brinca y se mece con un compas de 60 por minuto.
        SequentialAnimation {
            running: boton.vivo && Movimiento.anima
            onStopped: reposo.restart()
            onStarted: reposo.stop()
            ParallelAnimation {
                NumberAnimation { target: glifo; property: "giro"; to: 8; duration: 250; easing.type: Easing.InOutSine }
                NumberAnimation { target: glifo; property: "ancho"; to: 1.2; duration: 250; easing.type: Easing.OutQuad }
                NumberAnimation { target: glifo; property: "alto"; to: 1.08; duration: 250; easing.type: Easing.OutQuad }
            }
            SequentialAnimation {
                loops: Animation.Infinite
                Brinco { glifo: glifo; giro: -8 }
                Brinco { glifo: glifo; giro: 8 }
            }
        }
        ParallelAnimation {
            id: reposo
            NumberAnimation { target: glifo; properties: "giro,sube"; to: 0; duration: Movimiento.ms(500); easing.type: Easing.OutQuad }
            NumberAnimation { target: glifo; properties: "ancho,alto"; to: 1; duration: Movimiento.ms(200); easing.type: Easing.OutQuad }
        }
    }
    Letra {
        id: letrero
        opacity: Math.max(0, Math.min(1, (boton.apertura - 0.5) / 0.3))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -8
        y: 98
        text: boton.preguntando ? "¿Seguro?" : boton.texto
        osu: 21
        peso: Font.Bold
        tono: "#ffffff"
    }
    Suena { target: area }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPressedChanged: luz.ir(pressed ? 0.1 : 0, 1000, Easing.OutQuint); onClicked: boton.pulsar() }
}
