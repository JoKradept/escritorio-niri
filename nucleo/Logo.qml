import QtQuick
import QtQuick.Shapes
import qs.nucleo

// La galleta de osu! (OsuLogo.cs) con el logo de Arch: disco rosa con triangulos y anillo blanco. Late
// despacio, como cuando suena su musica, y crece con el raton encima.
Item {
    id: logo

    property real lado: 420
    property color tono: "#ff66ab"
    property bool latir: true
    signal pulsado

    width: lado
    height: lado

    // OsuLogo: crece con el raton (1.1) y se hunde al apretar (0.9).
    property real asoma: area.containsMouse ? 1.1 : 1
    property real hunde: area.pressed ? 0.9 : 1
    Behavior on asoma { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutElastic } }
    Behavior on hunde { NumberAnimation { duration: Movimiento.ms(area.pressed ? 1000 : 500); easing.type: area.pressed ? Easing.OutQuad : Easing.OutElastic } }
    // Un latido, 60 por minuto: se encoge en 60 ms y regresa despacio; con cada uno sale una onda.
    // Con Ritmo y no con una animacion infinita: esa redibuja la ventana entera en cada refresco.
    Ritmo { id: ritmo; activo: logo.latir && logo.visible && (logo.Window.window?.visible ?? false) }
    readonly property real latido: {
        const t = ritmo.t % 1000, x = t < 60 ? t / 60 : (t - 60) / 940;
        return t < 60 ? x * (2 - x) : Math.round(Math.pow(1 - x, 5) * 500) / 500;     // redondeado: al final ya no cambia nada
    }
    scale: asoma * hunde * (1 - 0.02 * latido)
    // Los triangulos avanzan parejo y cada latido los empuja: 540 ms de camino extra que se gastan en ~200.
    readonly property real camino: {
        const n = Math.floor(ritmo.t / 1000), t = ritmo.t % 1000;
        return ritmo.t + 540 * (n + (t < 60 ? 0 : (1 - Math.exp((60 - t) / 200)) / (1 - Math.exp(-4.7))));
    }

    Loader {
        anchors.centerIn: parent
        active: ritmo.anda && logo.lado >= 60 && Preferencias.leer("aspecto.barrasMusica", true) === true
        sourceComponent: BarrasLogo { galleta: logo.lado; paso: ritmo.t; opacity: 0.5 + 0.4 * logo.latido }
    }
    // Onda que sale con cada latido.
    Rectangle {
        anchors.centerIn: parent
        width: logo.lado * (1 + 0.04 * (1 - logo.latido))
        height: width
        radius: width / 2
        color: Tema.alfa("#ffffff", 0.15 * logo.latido)
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "#ffffff"
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: logo.lado * 0.05
        radius: width / 2
        color: logo.tono
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: logo.tono }
                GradientStop { position: 1; color: Qt.darker(logo.tono, 1.25) }
            }
        }
        Triangulos {
            anchors.fill: parent
            visible: logo.lado >= 60       // en la chiquita (el avatar) la taparian
            radio: parent.radius
            semilla: "arch"
            // TrianglesV2: todos de 300 sobre una galleta de 484, de pura orilla; arriba se pierden en el rosa.
            relleno: false
            cantidad: 15
            lados: [1, 1, 1].map(() => logo.lado * 0.62)
            varia: 0
            trazo: Math.max(0.8, logo.lado * 0.0045)
            tono: logo.tono
            tonoAbajo: Qt.hsva(logo.tono.hsvHue, Math.min(1, logo.tono.hsvSaturation * 1.19), logo.tono.hsvValue * 0.714, 1)
            vuelta: 34800
            demoras: [0.75, 1, 1]
            reloj: logo.camino
        }
        Rectangle { anchors.fill: parent; radius: parent.radius; color: "#ffffff"; opacity: 0; NumberAnimation on opacity { id: destello; running: false; from: 0.4; to: 0; duration: Movimiento.ms(1500); easing.type: Easing.OutExpo } }
        // Sombra suave que el aro echa hacia dentro, mas marcada arriba.
        Shape {
            id: aro
            readonly property real r: width / 2
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: aro.r; centerY: aro.r * 1.03; centerRadius: aro.r * 1.03
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0.92; color: "transparent" }
                    GradientStop { position: 1; color: "#40300018" }
                }
                PathAngleArc { centerX: aro.r; centerY: aro.r; radiusX: aro.r; radiusY: aro.r; startAngle: 0; sweepAngle: 360 }
            }
        }
        // El logo de Arch, en una caja de 100 x 100, y debajo su sombra: copias tenues cada vez mas abajo.
        Repeater {
            model: 3
            LogoArch { lado: logo.lado; required property int index; anchors.verticalCenterOffset: logo.lado * (0.006 * (index + 1) - 0.03); tinta: "#18300018" }
        }
        LogoArch { lado: logo.lado; tinta: "#ffffff" }
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { destello.restart(); logo.pulsado(); }
    }
}
