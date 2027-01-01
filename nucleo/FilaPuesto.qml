import QtQuick
import qs.nucleo

// Fila de la clasificacion de osu! (BeatmapLeaderboardScore): puesto, imagen, nombre, dos datos,
// numero grande y letra de rango. Todo se inclina junto; el texto va derecho.
// `propia`: el puesto va sobre verde, como la mejor puntuacion personal.
Item {
    id: fila

    property string puesto: ""
    property string imagen: ""
    property string glifo: "󰣆"
    property string chapa: ""               // pildora chica sobre el nombre (las banderas del juego)
    property color tonoChapa: Tema.azul
    property string hace: ""
    property string nombre: ""
    property string titulo1: ""
    property string dato1: ""
    property bool bien1: false              // en verde, como un combo perfecto
    property string titulo2: ""
    property string dato2: ""
    property bool bien2: false
    property string numero: ""
    property var marcas: []                 // [{ icono, tono }] debajo del numero (los mods)
    property string rango: "D"
    property bool propia: false
    property bool elegida: false
    signal pulsada
    signal pulsadaDoble

    readonly property color tonoRango: Tema.rangos[rango] ?? Tema.textoTenue
    readonly property real k: Tema.inclinacion
    readonly property bool encima: area.containsMouse
    readonly property color claro: encima || elegida ? Qt.lighter(Tema.superficie, 1.2) : Tema.superficie
    readonly property real anchoRango: 35
    readonly property real anchoNumero: 170

    implicitWidth: 590
    implicitHeight: 50

    // Todo el fondo lo pinta la grafica de una vez (sombras/fila.frag): con recortes, cada fila gastaba seis imagenes.
    Image {     // la portada: el icono hecho mancha de color
        id: mancha
        visible: false
        source: fila.imagen
        sourceSize: Qt.size(12, 12)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -2
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -fila.k, 0, fila.k * (fila.height / 2 + 2), 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        fragmentShader: Qt.resolvedUrl("sombras/fila.frag.qsb")
        readonly property vector2d tamano: Qt.vector2d(fila.width, fila.height)
        readonly property real conPortada: mancha.status === Image.Ready ? 1 : 0
        readonly property vector2d recorte: {      // llena el centro sin deformarse
            const r = (fila.width - 30 - fila.anchoNumero) / fila.height / (mancha.implicitWidth / Math.max(1, mancha.implicitHeight) || 1);
            return r > 1 ? Qt.vector2d(1, 1 / r) : Qt.vector2d(r, 1);
        }
        readonly property real anchoRango: fila.anchoRango
        readonly property real anchoNumero: fila.anchoNumero
        readonly property real propia: fila.propia ? 1 : 0
        readonly property real borde: fila.elegida && !fila.propia ? 2 : 0
        property color base: Tema.alfa(fila.claro, 0.45)
        Behavior on base { Tinte {} }
        readonly property color centro: Tema.alfa(fila.encima ? Qt.lighter(Tema.fondo, 1.25) : Tema.fondo, 0.55)
        readonly property color tapa0: Tema.alfa(Tema.fondo, 0.25)
        readonly property color tapa1: Tema.alfa(Tema.fondo, 0.9)
        readonly property color caja: Qt.tint(Tema.fondo, Tema.alfa(fila.tonoChapa, 0.35))
        readonly property color rango: fila.tonoRango
        readonly property color numero0: Tema.alfa(Tema.superficie, 0)
        readonly property color numero1: Qt.tint(Tema.alfa(fila.claro, 1), Tema.alfa(fila.tonoRango, 0.5))
        readonly property color orilla: Tema.azul
        readonly property var portada: mancha
    }

    Triangulos {
        anchors.right: parent.right
        width: fila.anchoRango
        height: parent.height
        radio: 10
        semilla: fila.nombre
        relleno: false
        cantidad: 4
        mover: true
        tono: Tema.alfa(Qt.darker(fila.tonoRango, 1.35), 0.8)
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -fila.k, 0, fila.k * fila.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }

    Item {
        x: 40
        width: 52
        height: parent.height
        Image {
            id: dibujo
            anchors.centerIn: parent
            width: 38
            height: 38
            sourceSize: Qt.size(76, 76)
            source: fila.imagen
            asynchronous: true
            visible: fila.imagen !== ""
        }
        Icono { visible: !dibujo.visible; anchors.centerIn: parent; text: fila.glifo; tam: "enorme"; tono: fila.tonoChapa }
    }

    Letra {
        width: 40
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: fila.puesto
        osu: 17
        peso: Font.Bold
        elide: Text.ElideNone
        tono: fila.propia ? Qt.rgba(0, 0, 0, 0.75) : Tema.contenido
    }
    Row {
        x: 105
        y: 7
        spacing: 5
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: letraChapa.implicitWidth + 10
            height: 13
            radius: 3
            color: fila.tonoChapa
            Letra { id: letraChapa; anchors.centerIn: parent; text: fila.chapa; osu: 11; peso: Font.Bold; tono: Tema.textoSobreColor }
        }
        Letra { anchors.verticalCenter: parent.verticalCenter; text: fila.hace; osu: 14; peso: Font.Medium; tono: Tema.contenido }
    }
    Letra { x: 103; y: 23; width: 124; text: fila.nombre; osu: 18; peso: Font.DemiBold }
    component Columna: Column {
        property alias titulo: arriba.text
        property alias dato: abajo.text
        property bool bien: false
        anchors.verticalCenter: parent.verticalCenter
        Letra { id: arriba; osu: 12; peso: Font.Bold; tono: Tema.contenido }
        Letra { id: abajo; osu: 15; peso: Font.DemiBold; tono: parent.bien ? "#b3ff66" : Tema.texto }
    }
    Columna { x: 235; titulo: fila.titulo1; dato: fila.dato1; bien: fila.bien1 }
    Columna { x: 329; titulo: fila.titulo2; dato: fila.dato2; bien: fila.bien2 }
    Column {
        anchors.right: parent.right
        anchors.rightMargin: fila.anchoRango + 11
        anchors.verticalCenter: parent.verticalCenter
        spacing: -4
        Letra { anchors.right: parent.right; text: fila.numero; osu: 30; peso: Font.Light; font.letterSpacing: 0.5 }
        Row {
            anchors.right: parent.right
            spacing: -4
            bottomPadding: 3
            Repeater {
                model: fila.marcas
                Item {
                    required property var modelData
                    width: 22
                    height: 15
                    Hexagono { anchors.fill: parent; relleno: modelData.tono }
                    Icono { anchors.centerIn: parent; text: modelData.icono; scale: 0.75; tam: "chico"; tono: Tema.textoSobreColor }
                }
            }
        }
    }
    Text {
        anchors.right: parent.right
        width: fila.anchoRango
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: fila.rango === "X" ? "SS" : fila.rango
        font.family: Tema.fuenteRango
        font.pixelSize: 14
        color: Qt.darker(fila.tonoRango, 3.2)
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fila.pulsada()
        onDoubleClicked: fila.pulsadaDoble()
    }
}
