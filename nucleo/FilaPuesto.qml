import QtQuick
import Quickshell.Widgets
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

    // Un solo recorte inclinado para todo el fondo: el icono, los degradados y la letra.
    Recorte {
        id: fondo
        anchors.fill: parent
        radius: 10
        color: Tema.alfa(fila.claro, 0.45)
        Behavior on color { Tinte {} }
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -fila.k, 0, fila.k * fila.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }

        Rectangle {
            visible: fila.propia
            width: 50
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#66ffcc" }
                GradientStop { position: 1; color: "#51a388" }
            }
        }
        ClippingRectangle {
            id: centro
            x: 40
            width: parent.width - x - fila.anchoNumero + 10
            height: parent.height
            radius: 10
            color: Tema.alfa(fila.encima ? Qt.lighter(Tema.fondo, 1.25) : Tema.fondo, 0.55)
            // Portada: el icono hecho mancha de color.
            Image {
                anchors.fill: parent
                source: fila.imagen
                sourceSize: Qt.size(12, 12)
                smooth: true
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: 0.5
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Tema.alfa(Tema.fondo, 0.25) }
                    GradientStop { position: 0.75; color: Tema.alfa(Tema.fondo, 0.9) }
                }
            }
            ClippingRectangle {
                width: 52
                height: parent.height
                radius: 10
                color: Qt.tint(Tema.fondo, Tema.alfa(fila.tonoChapa, 0.35))
            }
        }
        // Lado derecho: del transparente al color del rango.
        Rectangle {
            x: parent.width - fila.anchoNumero
            width: fila.anchoNumero - fila.anchoRango + 10
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Tema.alfa(fila.tonoRango, 0) }
                GradientStop { position: 1; color: fila.tonoRango }
            }
        }
        Rectangle {
            anchors.right: parent.right
            width: fila.anchoRango
            height: parent.height
            color: fila.tonoRango
            clip: true
        }
        Rectangle {
            x: parent.width - fila.anchoNumero
            width: fila.anchoNumero - fila.anchoRango
            height: parent.height
            radius: 10
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Tema.alfa(Tema.superficie, 0) }
                GradientStop { position: 1; color: Qt.tint(Tema.alfa(fila.claro, 1), Tema.alfa(fila.tonoRango, 0.5)) }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: "transparent"
            border.width: fila.elegida && !fila.propia ? 2 : 0
            border.color: Tema.azul
        }
    }

    // Fuera del recorte: adentro, moviendose, la ventana se dibujaria dos veces por paso.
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

    // El icono va fuera del recorte: adentro pasa por una imagen y se ve borroso.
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
