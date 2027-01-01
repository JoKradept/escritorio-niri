import QtQuick
import qs.nucleo

// Tarjeta con imagen, como las canciones del carrusel de osu! (PanelBeatmapSet): la imagen de fondo
// se oscurece en diagonal hacia la izquierda, donde van titulo, subtitulo, insignia y una Tira.
// Elegida: le sale una pestana blanca con flecha por la izquierda y la orilla brilla.
// `imagen` puede ser una foto o un icono; con `difuminar` queda como mancha de color y `icono`
// sale nitido y grande a la derecha, como el dibujo de la portada.
PanelCarrusel {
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
    property color tono: Tema.lima          // de la insignia
    property alias elementos: tira.elementos    // pildoras junto a la insignia (ver Tira)
    property string marca: ""               // icono chico junto al titulo (favorita)
    property bool elegida: false
    signal pulsadoElemento(int indice)

    readonly property bool conDibujo: icono !== ""
    readonly property real xDibujo: width - pestana - 92 - margenDibujo

    implicitHeight: 72
    activa: elegida
    compas: 2
    pestana: elegida ? 18 : 0
    Behavior on pestana { NumberAnimation { duration: Movimiento.ms(tarjeta.elegida ? 600 : 400); easing.type: tarjeta.elegida ? Easing.OutElastic : Easing.OutQuint; easing.period: 1.2 } }
    velada: true
    foto: laFoto
    acerca: difuminar ? 1.35 : 1            // los iconos traen orilla vacia: agrandado, el color llega hasta los lados
    dibujo: elDibujo
    lugar: {                                // el dibujo entero en 92 x altoDibujo
        if (elDibujo.status !== Image.Ready) return Qt.rect(0, 0, 0, 0);
        const z = Math.min(92 / elDibujo.implicitWidth, altoDibujo / elDibujo.implicitHeight), w = elDibujo.implicitWidth * z, h = elDibujo.implicitHeight * z;
        return Qt.rect(xDibujo + 46 - w / 2, (height - h) / 2, w, h);
    }

    Image {
        id: laFoto
        visible: false
        source: tarjeta.imagen
        // Difuminar sin efecto: la imagen se carga de 12 px y se estira suavizada. Los iconos necesitan
        // las dos medidas; con una no se dibujan.
        sourceSize: tarjeta.difuminar ? Qt.size(12, 12) : Qt.size(640, 0)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Image {
        id: elDibujo
        visible: false
        source: tarjeta.icono
        sourceSize: Qt.size(184, 184)
        asynchronous: true
    }
    Icono {
        x: (tarjeta.pestana - width) / 2 + 1
        visible: opacity > 0
        opacity: tarjeta.elegida ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(400); easing.type: Easing.OutQuint } }
        anchors.verticalCenter: parent.verticalCenter
        text: "󰅂"
        tam: "chico"
        scale: 0.8
        tono: Tema.fondo
    }
    Icono {
        visible: !tarjeta.conDibujo && text !== ""
        x: parent.width - width - tarjeta.margenDibujo - 20
        anchors.verticalCenter: parent.verticalCenter
        text: tarjeta.glifo
        tam: "gigante"
        tono: Qt.darker(tarjeta.tono, 1.3)      // como si llevara encima la sombra del fondo
    }

    readonly property real anchoTexto: conDibujo ? xDibujo + 25 : width - pestana - (glifo !== "" ? 150 : 31)
    LetraSombra {
        id: elTitulo
        x: tarjeta.pestana + 15
        y: 16.25 - height / 2
        width: Math.min(implicitWidth, tarjeta.anchoTexto - (marca.visible ? 24 : 0))
        textFormat: Text.PlainText
        text: tarjeta.titulo
        osu: 22
        peso: Font.Black
        tono: "#ffffff"
    }
    Icono { id: marca; visible: text !== ""; x: elTitulo.x + elTitulo.width + 6; anchors.verticalCenter: elTitulo.verticalCenter; text: tarjeta.marca; tam: "chico"; tono: Tema.rosa }
    LetraSombra {
        x: elTitulo.x
        y: 35.25 - height / 2
        width: Math.min(implicitWidth, tarjeta.anchoTexto)      // si cabe, no se vuelve a acomodar al rodar
        textFormat: Text.PlainText
        text: tarjeta.subtitulo
        osu: 16
        peso: Font.Bold
        font.letterSpacing: -0.4
        tono: "#ffffff"
    }
    Row {
        x: elTitulo.x
        y: 47.25
        height: 14
        Insignia {
            id: ins
            visible: tarjeta.insignia !== ""
            anchors.verticalCenter: parent.verticalCenter
            texto: tarjeta.insignia
            mayusculas: true
            recta: true
            tono: tarjeta.tono
            tonoTexto: Tema.superficie
            height: 13
        }
        Item { visible: ins.visible; width: 10; height: 1 }
        Rectangle {     // circulo del modo de juego
            visible: tarjeta.elementos.length > 0
            width: 14; height: 14; radius: 7
            color: "transparent"
            border.width: 1
            border.color: "#ffffff"
            Rectangle { anchors.centerIn: parent; width: 9.6; height: 9.6; radius: 4.8; color: "#ffffff" }
        }
        Tira { id: tira; chica: true; maximo: 12; height: 14; onPulsado: i => tarjeta.pulsadoElemento(i) }
    }
}
