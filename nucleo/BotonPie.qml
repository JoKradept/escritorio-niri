import QtQuick
import qs.nucleo

// Boton del pie de osu! (Mods, Aleatorio, Opciones): icono de color, texto y una linea del
// tono abajo. Va pegado a una orilla inferior: por abajo sale recto, como cortado por ella.
// Con el raton encima se aclara. `activo`: se llena del tono (p. ej. su panel esta abierto).
// `orilla: "arriba"`: al reves, para un panel superior: pegado arriba, la linea arriba y baja al pasar.
Item {
    id: boton

    property string texto: ""
    property string icono: ""
    property color tono: Tema.lima
    property bool activo: false
    property string orilla: "abajo"     // "abajo" | "arriba"
    // Color de la raya de la orilla. Activo, por defecto es el del texto (oscuro sobre tonos claros):
    // si no se distingue del fondo, se pone otro.
    property color tonoRaya: activo ? colorTexto : tono
    signal pulsado

    implicitWidth: 116                  // medidas de ScreenFooterButton
    implicitHeight: 65

    readonly property real k: Tema.inclinacion
    readonly property bool arriba: orilla === "arriba"
    property color colorTexto: activo ? Tema.sobre(tono) : "#ffffff"
    readonly property color base: area.containsMouse ? Tema.claro(Tema.superficie, 0.2) : Tema.superficie
    property color fondoArriba: activo ? tono : base
    property color fondoAbajo: activo ? tono : Qt.tint(base, Tema.alfa(tono, 0.2))
    Behavior on colorTexto { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }
    Behavior on fondoArriba { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }
    Behavior on fondoAbajo { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }

    // Recorta solo por abajo: a los lados y arriba deja lugar a la inclinacion y a la subida.
    Item {
        id: recorte
        readonly property real lado: boton.k * boton.height
        readonly property real arriba: 14
        x: -lado
        y: -arriba
        width: boton.width + 2 * lado
        height: boton.height + arriba
        clip: true
        // Al reves: el mismo dibujo volteado sobre el centro del boton (la diagonal tambien se voltea).
        transform: Scale { origin.y: boton.height / 2 + recorte.arriba; yScale: boton.arriba ? -1 : 1 }

        Forma {
            readonly property real extra: 20        // lo que queda cortado
            x: recorte.lado - boton.k * extra / 2   // misma diagonal aunque sea mas alta
            y: recorte.arriba
            width: boton.width
            height: boton.height + extra
            radius: 10
            Rectangle {     // el destello al pulsarlo
                anchors.fill: parent
                radius: 10
                color: "#ffffff"
                opacity: 0
                visible: opacity > 0
                NumberAnimation on opacity { id: destello; running: false; from: 0.9; to: 0; duration: Movimiento.ms(800); easing.type: Easing.OutQuint }
            }
            gradient: Gradient {
                GradientStop { position: 0.0; color: boton.fondoArriba }
                GradientStop { position: 0.86; color: boton.fondoAbajo }
            }
        }
        Rectangle {
            // Centrada en la orilla de abajo, que por la diagonal queda a la izquierda.
            x: recorte.lado + (boton.width - width) / 2 - boton.k * boton.height / 2
            y: parent.height - 3
            width: boton.width - 16
            height: 5
            radius: 2
            color: boton.tonoRaya
            Behavior on color { Tinte {} }
        }
    }

    Column {
        id: contenido
        anchors.horizontalCenter: parent.horizontalCenter
        y: boton.arriba ? boton.height - 11 - contenido.height : 9.5
        spacing: 8
        Item {
            id: dibujo
            anchors.horizontalCenter: parent.horizontalCenter
            width: glifo.width
            height: glifo.height
            Icono { id: glifo; text: boton.icono; tono: boton.activo ? boton.colorTexto : boton.tono }
        }
        LetraSombra {
            visible: boton.texto !== ""        // sin texto: solo el icono (barras bajas)
            anchors.horizontalCenter: parent.horizontalCenter
            text: boton.texto
            osu: 16
            peso: Font.Medium
            style: boton.activo ? Text.Normal : Text.Raised
            tono: boton.colorTexto
        }
    }

    Suena { target: area; tipo: "button" }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { destello.restart(); boton.pulsado(); }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { boton.pulsado(); })
    Enfoque {}
}
