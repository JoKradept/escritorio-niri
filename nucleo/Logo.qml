import QtQuick
import QtQuick.Shapes
import qs.nucleo

// La galleta de osu! con el logo de Arch: disco rosa con triangulos y anillo blanco. Late despacio y
// crece con el raton encima.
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
    scale: asoma * hunde * (1 - 0.014 * latido)

    // Onda que sale con cada latido.
    Rectangle {
        anchors.centerIn: parent
        width: logo.lado * (1 + 0.03 * (1 - logo.latido))
        height: width
        radius: width / 2
        color: Tema.alfa("#ffffff", 0.12 * logo.latido)
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "#ffffff"
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: logo.lado * 0.055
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
            cantidad: 16
            tono: Tema.alfa(Qt.darker(logo.tono, 1.45), 0.5)
            mover: logo.latir
        }
        Rectangle { anchors.fill: parent; radius: parent.radius; color: "#ffffff"; opacity: 0; NumberAnimation on opacity { id: destello; running: false; from: 0.4; to: 0; duration: Movimiento.ms(1500); easing.type: Easing.OutExpo } }
        // El logo de Arch, en una caja de 100 x 100.
        Shape {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -logo.lado * 0.03
            width: 100
            height: 100
            scale: logo.lado * 0.0054
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: "#ffffff"
                PathSvg { path: "M50.05 0Q50.9 1.9 53.21 7.27Q55.53 12.64 56.16 14.23Q56.8 15.81 58.96 20.76Q61.12 25.71 62.43 28.45Q63.75 31.19 66.54 36.78Q69.34 42.36 72.23 47.73Q75.13 53.11 79.14 60.91Q83.14 68.7 88.09 77.77Q82.72 74.6 74.29 72.29Q77.34 73.97 80.24 75.87Q83.14 77.77 84.56 78.71Q85.99 79.66 88.46 81.66Q90.94 83.67 91.57 84.3Q98 95.89 100 99.89Q75.87 85.99 60.91 83.03Q61.54 80.72 61.54 77.77Q61.75 70.18 58.54 64.38Q55.32 58.59 50.63 58.27Q45.94 57.96 42.52 63.01Q39.09 68.07 38.88 75.66V76.29Q38.88 79.45 39.52 83.03Q24.45 85.99 0 99.89Q26.77 52.05 36.46 31.61Q41.83 36.04 50.79 39.83Q44.05 35.19 37.83 28.45Q41.2 21.71 50.05 0Z" }
            }
        }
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
