import QtQuick
import qs.nucleo

// Boton del pie de osu! (Mods, Aleatorio, Opciones): icono de color, texto y una linea del
// tono abajo. Va pegado a una orilla inferior: por abajo sale recto, como cortado por ella.
// Con el raton encima sube un poco. `activo`: se llena del tono (p. ej. su panel esta abierto).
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
    property color fondoArriba: activo ? tono : area.containsMouse ? Tema.superficie2 : Tema.superficie
    property color fondoAbajo: activo ? tono : Qt.tint(area.containsMouse ? Tema.superficie2 : Tema.superficie, Tema.alfa(tono, 0.2))
    Behavior on colorTexto { Tinte {} }
    Behavior on fondoArriba { Tinte {} }
    Behavior on fondoAbajo { Tinte {} }
    readonly property real subida: sube.valor
    Resorte { id: sube; meta: area.containsMouse && !area.pressed ? 6 : 0; tipo: "vivo" }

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
            y: recorte.arriba - boton.subida
            width: boton.width
            height: boton.height + extra
            radius: 10
            gradient: Gradient {
                GradientStop { position: 0.0; color: boton.fondoArriba }
                GradientStop { position: 0.86; color: boton.fondoAbajo }
            }
        }
        Rectangle {
            // Centrada en la orilla de abajo, que por la diagonal queda a la izquierda.
            x: recorte.lado + (boton.width - width) / 2 - boton.k * boton.height / 2
            y: parent.height - 3
            width: boton.width * raya.valor
            Resorte { id: raya; meta: boton.activo ? 0.5 : 0.86; tipo: "vivo" }
            height: 5
            radius: 2
            color: boton.tonoRaya
            Behavior on color { Tinte {} }
        }
    }

    Column {
        id: contenido
        anchors.horizontalCenter: parent.horizontalCenter
        y: boton.arriba ? boton.height - 11 - contenido.height + boton.subida : 11 - boton.subida
        spacing: 8
        Item {
            id: dibujo
            anchors.horizontalCenter: parent.horizontalCenter
            width: glifo.width
            height: glifo.height
            Apriete { objetivo: dibujo; presionado: area.pressed; minimo: 0.8 }
            Icono { id: glifo; text: boton.icono; tam: "grande"; tono: boton.activo ? boton.colorTexto : boton.tono }
        }
        Texto {
            visible: boton.texto !== ""        // sin texto: solo el icono (barras bajas)
            anchors.horizontalCenter: parent.horizontalCenter
            text: boton.texto
            tipo: "control"
            font.weight: boton.activo ? Font.Bold : Font.Normal
            tono: boton.colorTexto
        }
    }

    Suena { target: area; tipo: "button" }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: boton.pulsado()
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { boton.pulsado(); })
    Enfoque {}
}
