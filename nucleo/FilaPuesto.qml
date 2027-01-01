import QtQuick
import QtQuick.Shapes
import qs.nucleo

// Fila de la clasificacion de osu!: medidas, colores y tiempos de BeatmapLeaderboardScore.cs (MIT), comprobados
// contra su dibujo real. Puesto, imagen, nombre, dos datos, numero grande y letra de rango.
// Todo se inclina junto; el texto va derecho. `propia`: el puesto sobre verde, como la mejor puntuacion personal.
Item {
    id: fila

    property string puesto: ""
    property string imagen: ""
    property string glifo: "󰣆"
    property string insignia: ""            // icono en un cuadro del tamano de la bandera del juego
    property color tono: Tema.azul          // de la insignia, y del cuadro si no hay imagen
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
    property vector2d velo: Qt.vector2d(1, 1)       // opacidad arriba y abajo, para desvanecerse en la orilla de una lista
    signal pulsada
    signal pulsadaDoble

    readonly property color tonoRango: Tema.rangos[rango] ?? Tema.textoTenue
    readonly property real k: Tema.inclinacion
    readonly property bool encima: area.containsMouse
    function claro(c) { return encima ? Qt.rgba(Math.min(1, c.r * 1.2), Math.min(1, c.g * 1.2), Math.min(1, c.b * 1.2), 1) : c; }
    function visto(y) { return Math.max(0, Math.min(1, velo.x + (velo.y - velo.x) * y / height)); }

    implicitWidth: 590
    implicitHeight: 50

    Image {     // la portada: el icono hecho mancha de color
        id: mancha
        visible: false
        source: fila.imagen
        sourceSize: Qt.size(12, 12)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Ritmo { id: ritmo; activo: fila.visible && (fila.Window.window?.visible ?? false) }
    // Todo el fondo lo pinta la grafica de una vez, con los triangulos.
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -2
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -fila.k, 0, fila.k * (fila.height / 2 + 2), 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        fragmentShader: Qt.resolvedUrl("sombras/filapuesto.frag.qsb")
        readonly property vector2d tamano: Qt.vector2d(fila.width, fila.height)
        readonly property real conPortada: mancha.status === Image.Ready ? 1 : 0
        readonly property vector2d recorte: {      // llena el centro sin deformarse
            const r = (fila.width - 210) / fila.height / (mancha.implicitWidth / Math.max(1, mancha.implicitHeight) || 1);
            return r > 1 ? Qt.vector2d(1, 1 / r) : Qt.vector2d(r, 1);
        }
        readonly property vector2d velo: fila.velo
        readonly property real propia: fila.propia ? 1 : 0
        readonly property real semilla: { let s = 7; for (const c of fila.nombre) s = (s * 31 + c.charCodeAt(0)) % 6007; return s / 1000; }
        readonly property real t: ritmo.t / 1000 % 3600
        property color base: fila.claro(Tema.superficie)
        property color centro: fila.claro(Tema.fondo)
        Behavior on base { ColorAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
        Behavior on centro { ColorAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
        readonly property color caja: Qt.tint(Tema.fondo, Tema.alfa(fila.tono, 0.35))
        readonly property color rango: fila.tonoRango
        readonly property var portada: mancha
    }

    Item {
        x: 40
        width: 50
        height: parent.height
        opacity: fila.visto(25)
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
        Icono { visible: !dibujo.visible; anchors.centerIn: parent; text: fila.glifo; tam: "enorme"; tono: fila.tono }
    }

    LetraSombra {
        width: 40
        y: 16
        horizontalAlignment: Text.AlignHCenter
        text: fila.puesto
        osu: 18
        peso: Font.Bold
        elide: Text.ElideNone
        style: fila.propia ? Text.Normal : Text.Raised
        tono: fila.propia ? Tema.superficie : Tema.texto
        opacity: fila.visto(25)
    }
    Rectangle {
        x: 103
        y: 9
        width: 20
        height: 14
        radius: 2
        color: fila.tono
        opacity: fila.visto(16)
        Icono { anchors.centerIn: parent; text: fila.insignia; tam: "chico"; scale: 0.7; tono: Tema.textoSobreColor }
    }
    LetraSombra { x: 128; y: 7; text: fila.hace; osu: 14; peso: Font.Bold; tono: Tema.contenido; opacity: fila.visto(16) }
    LetraSombra { x: 100; y: 23; width: datos.x - x - 8; text: fila.nombre; osu: 18; peso: Font.Bold; font.letterSpacing: -0.5; opacity: fila.visto(32) }

    component Columna: Item {
        property alias titulo: arriba.text
        property alias dato: abajo.text
        property bool bien: false
        property real minimo: 55
        width: Math.max(minimo, arriba.implicitWidth)
        height: fila.height
        LetraSombra { id: arriba; y: 11; osu: 12; peso: Font.Bold; font.letterSpacing: -0.4; tono: Tema.contenido; opacity: fila.visto(17) }
        LetraSombra { id: abajo; y: 23; osu: 16; peso: Font.Medium; tono: parent.bien ? "#b3ff66" : Tema.texto; opacity: fila.visto(32) }
    }
    Row {
        id: datos
        x: fila.width - 180 - width
        spacing: 20
        Columna { minimo: 60; titulo: fila.titulo1; dato: fila.dato1; bien: fila.bien1 }
        Columna { titulo: fila.titulo2; dato: fila.dato2; bien: fila.bien2 }
    }
    LetraSombra {
        id: cifra
        anchors.right: parent.right
        anchors.rightMargin: 45 + font.letterSpacing
        y: fila.marcas.length > 0 ? -1 : 9.3
        text: fila.numero
        osu: 28
        peso: Font.Light
        font.family: Tema.fuenteCifras
        font.letterSpacing: -1.5
        opacity: fila.visto(y + 15)
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 45
        y: 27
        spacing: -9.3
        opacity: fila.visto(35)
        Repeater {
            model: fila.marcas
            Item {
                required property var modelData
                width: 23.3
                height: 16.4
                Hexagono { anchors.fill: parent; relleno: modelData.tono }
                Icono { anchors.centerIn: parent; text: modelData.icono; scale: 0.75; tam: "chico"; tono: Qt.darker(modelData.tono, 10) }
            }
        }
    }

    // La letra: dorada en S y SS; en las demas, un oscuro de su color.
    readonly property var tinta: ({ X: ["#ffe7a8", "#ffb800"], S: ["#ffe7a8", "#ffb800"], A: ["#275227"], B: ["#553a2b"], C: ["#473625"], D: ["#512525"] })[rango] ?? ["#cc3333"]
    Text {
        id: letra
        x: fila.width - 35
        width: 35 + font.letterSpacing
        y: 24.4 - height / 2
        horizontalAlignment: Text.AlignHCenter
        text: fila.rango === "X" ? "SS" : fila.rango
        font.family: Tema.fuenteRango
        font.pixelSize: 12
        font.letterSpacing: -1.5
        color: fila.tinta[0]
        style: Text.Raised
        styleColor: "#4d000000"
        opacity: fila.visto(25)
    }
    Shape {     // el degradado, encima: un Text solo lleva un color
        visible: fila.tinta.length > 1
        anchors.fill: letra
        opacity: letra.opacity
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient { y1: letra.height / 2 - 4.7; y2: letra.height / 2 + 4.7; GradientStop { position: 0; color: fila.tinta[0] } GradientStop { position: 1; color: fila.tinta[1] ?? fila.tinta[0] } }
            PathText { x: (letra.width - letra.contentWidth) / 2; y: 4; text: letra.text; font: letra.font }
        }
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -2
        anchors.bottomMargin: -2
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fila.pulsada()
        onDoubleClicked: fila.pulsadaDoble()
    }
}
