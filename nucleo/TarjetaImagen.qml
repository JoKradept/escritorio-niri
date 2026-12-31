import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.nucleo

// Tarjeta con imagen, como las canciones del carrusel de osu! (PanelBeatmapSet): la imagen de fondo
// se oscurece en diagonal hacia la izquierda, donde van titulo, subtitulo, insignia y una Tira.
// Elegida: le sale una pestana blanca con flecha por la izquierda y la orilla brilla.
// `imagen` puede ser una foto o un icono; con `difuminar` queda como mancha de color y `icono`
// sale nitido y grande a la derecha, como el dibujo de la portada.
Item {
    id: tarjeta

    property string titulo: ""
    property string subtitulo: ""
    property string imagen: ""
    property bool difuminar: false
    property string icono: ""               // dibujo nitido a la derecha (opcional)
    property string glifo: ""               // caracter de Nerd Font si no hay `icono`
    property real altoDibujo: 92            // los iconos se salen un poco de la tarjeta; una foto debe caber
    property real margenDibujo: 70          // del dibujo a la orilla derecha
    property string insignia: ""
    property color tono: Tema.lima          // de la insignia; tambien tine el fondo
    property alias elementos: tira.elementos    // pildoras junto a la insignia (ver Tira)
    property string marca: ""               // icono chico junto al titulo (favorita)
    property bool elegida: false
    property color contorno: Tema.girar("#4ebfff")
    readonly property bool encima: sobre.hovered
    signal pulsada
    signal pulsadoElemento(int indice)

    readonly property real pestana: 18

    implicitWidth: 420
    implicitHeight: 72

    // Orilla: sombra normal, o brillo si es la elegida.
    Rectangle {
        anchors.fill: marco
        anchors.margins: -1.5
        radius: marco.radius + 1.5
        color: "transparent"
        border.width: 4
        border.color: tarjeta.contorno
        opacity: tarjeta.elegida ? 0.8 : 0
        visible: opacity > 0
        Behavior on opacity { Fundido {} }
        layer.enabled: visible
        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 6 }
    }

    Rectangle {
        id: marco
        width: parent.width
        height: parent.height
        radius: 10
        color: "#ffffff"
        opacity: Math.max(0, Math.min(1, sale.valor * 3))
        Resorte { id: sale; meta: tarjeta.elegida ? 1 : 0; respuesta: 0.32; freno: tarjeta.elegida ? 0.5 : 1 }
        Icono {
            x: (tarjeta.pestana * sale.valor - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅂"
            tam: "chico"
            tono: Tema.fondo
        }
    }

    Item {
        id: cuerpo
        // Toda la tarjeta, tambien sobre las pildoras: con el MouseArea de abajo, pasar a una
        // contaba como salir y la tarjeta brincaba.
        HoverHandler { id: sobre }
        x: tarjeta.pestana * Math.max(0, sale.valor)
        width: parent.width - x
        height: parent.height

        // Solo la imagen se recorta redonda: ClippingRectangle pasa lo que lleva dentro por una imagen
        // y las letras se ven borrosas con escala 1.2.
        ClippingRectangle {
            anchors.fill: parent
            radius: 10
            color: Qt.tint(Tema.superficie, Tema.alfa(tarjeta.tono, 0.2))

            Image {
                anchors.fill: parent
                // Los iconos traen orilla vacia: agrandado, el color llega hasta los lados.
                scale: tarjeta.difuminar ? 1.35 : 1
                visible: tarjeta.imagen !== ""
                source: tarjeta.imagen
                // Difuminar sin efecto: la imagen se carga de 12 px y se estira suavizada. Un MultiEffect
                // se recalculaba en cada cuadro del scroll (el ancho cambia con la curva) y era casi
                // todo el costo del menu. Los iconos necesitan las dos medidas; con una no se dibujan.
                sourceSize: tarjeta.difuminar ? Qt.size(12, 12) : Qt.size(640, 0)
                smooth: true
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Image {
                id: dibujo
                visible: tarjeta.icono !== ""
                x: parent.width - width - tarjeta.margenDibujo
                anchors.verticalCenter: parent.verticalCenter
                width: 92
                height: tarjeta.altoDibujo
                scale: late.valor
                Resorte { id: late; meta: area.pressed ? 0.95 : sobre.hovered ? 1.06 : 1; tipo: "vivo" }
                sourceSize: Qt.size(184, 184)
                source: tarjeta.icono
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            Icono {
                visible: !dibujo.visible && text !== ""
                x: parent.width - width - tarjeta.margenDibujo - 20
                anchors.verticalCenter: parent.verticalCenter
                text: tarjeta.glifo
                tam: "gigante"
                tono: tarjeta.tono
            }
            // Sombra en diagonal, con los tramos de PanelSetBackground.
            Rectangle {
                width: parent.width * 1.1
                height: parent.height
                antialiasing: true
                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.8, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, tarjeta.difuminar ? 0.62 : 0.5) }
                    GradientStop { position: 0.38; color: Qt.rgba(0, 0, 0, tarjeta.difuminar ? 0.55 : 0.5) }
                    GradientStop { position: 0.57; color: Qt.rgba(0, 0, 0, 0.3) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.2) }
                }
            }
            Rectangle {     // aclarado con el raton
                anchors.fill: parent
                color: Tema.azul
                opacity: area.pressed ? 0.2 : sobre.hovered ? 0.1 : 0
                Behavior on opacity { NumberAnimation { duration: Movimiento.ms(sobre.hovered ? 100 : 700); easing.type: Easing.OutQuint } }
            }
            Suena { target: area }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { destello.restart(); tarjeta.pulsada(); }
            }
        }

        Column {
            x: 15
            width: Math.min(parent.width - x - 16, dibujo.visible ? dibujo.x - x + 40 : 9999)
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -1
            Row {
                spacing: 6
                Letra { width: Math.min(implicitWidth, tarjeta.width - (tarjeta.glifo !== "" && !dibujo.visible ? 200 : 150)); textFormat: Text.PlainText; text: tarjeta.titulo; osu: 22; peso: Font.Bold; tono: "#ffffff"; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
                Icono { visible: tarjeta.marca !== ""; anchors.verticalCenter: parent.verticalCenter; text: tarjeta.marca; tam: "chico"; tono: Tema.rosa }
            }
            Letra { width: parent.width; visible: text !== ""; textFormat: Text.PlainText; text: tarjeta.subtitulo; osu: 16; peso: Font.DemiBold; tono: "#ffffff"; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35) }
            Row {
                spacing: 6
                topPadding: 3
                Insignia {
                    visible: tarjeta.insignia !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1.5
                    texto: tarjeta.insignia
                    mayusculas: true
                    recta: true
                    tono: tarjeta.tono
                    height: 13
                }
                Rectangle {     // circulo del modo de juego
                    visible: tarjeta.elementos.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1.5
                    width: 13; height: 13; radius: 6.5
                    color: "transparent"
                    border.width: 1.2
                    border.color: "#ffffff"
                    Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 4.5; color: "#ffffff" }
                }
                Tira { id: tira; chica: true; maximo: 14; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 1.5; height: 13; onPulsado: i => tarjeta.pulsadoElemento(i) }
            }
        }
        Rectangle {     // destello al elegir
            anchors.fill: parent
            radius: 10
            color: "#ffffff"
            opacity: 0
            visible: opacity > 0
            NumberAnimation on opacity { id: destello; running: false; from: 0.4; to: 0; duration: Movimiento.ms(1000); easing.type: Easing.OutQuint }
        }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, tarjeta, () => { tarjeta.pulsada(); })
    Enfoque { inclinacion: 0 }
}
