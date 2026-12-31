import QtQuick
import Quickshell.Widgets
import qs.nucleo
import "clases.js" as Clases

// Lo elegido, completo: arriba que es (como la ficha de la cancion en osu!) y abajo su contenido:
// el texto entero, la imagen o el color.
Item {
    id: vista
    property var v
    // Conserva la ultima mientras se cierra o cuando nada coincide.
    property var cosa: null
    readonly property var actual: v.cosa
    // Como se dibuja un texto; se abre en lo que parece ser y las pestanas lo cambian.
    property string forma: "texto"
    readonly property bool conColores: forma === "codigo" || forma === "json"
    readonly property bool dibujada: cosa?.tipo === "imagen" || forma === "svg"
    onActualChanged: if (actual) { if (cosa?.clave !== actual.clave) forma = Clases.formaDe(actual); cosa = actual; rec.saltar(0); } else if (v.datos.cosas.length === 0) cosa = null
    readonly property var clase: cosa ? Clases.de(cosa) : null
    readonly property bool esColor: cosa?.clase === "color"
    readonly property color tono: !cosa ? Tema.lima : esColor ? cosa.texto.trim() : Tema[clase.tono]
    readonly property real k: Tema.inclinacion
    readonly property real derecha: v.colIzq + 7        // la orilla derecha, en y = 0

    Item {
        width: parent.width
        height: 163
        transform: Translate { x: entra1.corrida }
        opacity: entra1.opacidad
        Llegada { id: entra1; distancia: -150; respuesta: 0.5; freno: 1 }
        Component.onCompleted: entra1.entrar(0)
        Cuna { x: -80; y: -10; height: 173; width: vista.derecha - x - vista.k * (y + height / 2) }
        MouseArea { width: vista.derecha - 40; height: parent.height; acceptedButtons: Qt.AllButtons }
        Insignia { x: 16.5; y: 55; height: 15; recta: true; mayusculas: true; tono: vista.tono; tonoTexto: Tema.sobre(vista.tono); texto: vista.clase?.nombre ?? "—" }
        Pestanas {
            visible: opciones.length > 0
            x: vista.derecha - vista.k * 65 - 24 - width
            y: 49
            compacta: true
            opciones: vista.cosa ? Clases.formas(vista.cosa) : []
            valor: vista.forma
            activeFocusOnTab: false
            onElegido: x => { vista.forma = x; rec.saltar(0); vista.v.enfocar(); }
        }
        Letra { x: 16.5; y: 74; width: vista.derecha - 70; elide: Text.ElideRight; textFormat: Text.PlainText; text: vista.cosa ? Clases.titulo(vista.cosa) : "Nada elegido"; osu: 33; peso: Font.Medium }
        Row {
            y: 122
            spacing: 7
            DatoCuna {
                conFondo: true
                margen: 16.5
                pulsable: vista.cosa !== null
                activo: vista.v.fija
                icono: "󰐃"
                texto: activo ? "Fijada" : "Fijar"
                onPulsado: vista.v.fijar()
            }
            Item { width: 2; height: 1 }
            DatoCuna { icono: "󰅐"; texto: vista.cosa ? Clases.hace(vista.cosa.cuando, vista.v.ahora) : "—" }
            Item { width: 2; height: 1 }
            DatoCuna { icono: "󰋊"; texto: vista.cosa ? Clases.peso(vista.cosa.bytes) : "—" }
            Item { width: 2; height: 1 }
            DatoCuna { visible: vista.cosa?.tipo === "texto"; icono: "󰦨"; texto: (vista.cosa?.letras ?? 0) + " letras" }
        }
    }

    // ---- el contenido
    Item {
        id: abajo
        y: 172
        width: parent.width
        height: 566
        visible: vista.cosa !== null
        transform: Translate { x: entra2.corrida }
        opacity: entra2.opacidad
        Llegada { id: entra2; distancia: -150; respuesta: 0.55; freno: 1 }
        Component.onCompleted: entra2.entrar(1)
        Cuna { x: -80; height: parent.height; width: vista.derecha - x - vista.k * (abajo.y + height / 2) }
        MouseArea { width: vista.derecha - 100; height: parent.height; acceptedButtons: Qt.AllButtons; onWheel: r => rec.rueda(r) }

        // Lo de adentro va derecho: cabe hasta donde la diagonal es mas angosta.
        Item {
            id: caja
            x: 16.5
            y: 16
            width: vista.derecha - vista.k * (abajo.y + abajo.height) - x - 14
            height: parent.height - 32

            // Gris medio detras de un SVG: suele venir sin fondo y asi se ve tanto si es negro como si es blanco.
            Rectangle { visible: vista.forma === "svg" && dibujo.status === Image.Ready; width: dibujo.paintedWidth; height: dibujo.paintedHeight; radius: 6; color: Tema.textoTenue }
            Letra { visible: vista.forma === "svg" && dibujo.status === Image.Error; text: "No se pudo dibujar este SVG."; osu: 16; tono: Tema.contenido }
            Image {
                id: dibujo
                visible: vista.dibujada
                anchors.fill: parent
                source: visible ? "file://" + vista.cosa.archivo : ""
                sourceSize: Qt.size(1400, 0)
                fillMode: Image.PreserveAspectFit
                verticalAlignment: Image.AlignTop
                horizontalAlignment: Image.AlignLeft
                asynchronous: true
                smooth: true
            }
            Column {
                visible: vista.esColor
                width: parent.width
                spacing: 14
                Rectangle { width: parent.width; height: 300; radius: 10; color: vista.tono; border.width: 1; border.color: Tema.alfa(Tema.texto, 0.2) }
                Row {
                    spacing: 30
                    component Cifra: Column {
                        property alias que: a.text
                        property alias cuanto: b.text
                        Letra { id: a; osu: 14; peso: Font.Bold; tono: Tema.contenido }
                        Letra { id: b; osu: 20; peso: Font.DemiBold }
                    }
                    readonly property color c: vista.tono
                    Cifra { que: "RGB"; cuanto: [parent.c.r, parent.c.g, parent.c.b].map(x => Math.round(x * 255)).join(", ") }
                    Cifra { que: "HSL"; cuanto: Math.round(Math.max(0, parent.c.hslHue) * 360) + "°, " + Math.round(parent.c.hslSaturation * 100) + " %, " + Math.round(parent.c.hslLightness * 100) + " %" }
                }
            }
            Flickable {
                id: hoja
                visible: vista.cosa?.tipo === "texto" && !vista.esColor && !vista.dibujada
                anchors.fill: parent
                anchors.bottomMargin: enlace.visible ? 54 : 0
                clip: true
                interactive: false
                contentHeight: letras.height
                contentY: rec.valor
                Recorrido { id: rec; maximo: Math.max(0, letras.height - hoja.height) }
                Letra {
                    id: letras
                    width: hoja.width
                    textFormat: vista.forma === "markdown" ? Text.MarkdownText : vista.conColores ? Text.RichText : Text.PlainText
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    readonly property string resto: vista.cosa?.cortado ? "\n\n… (se copia completo)" : ""
                    text: vista.cosa?.tipo !== "texto" ? "" : vista.forma === "markdown" ? Clases.seguro(vista.cosa.texto) + resto
                        : vista.conColores ? Clases.pintar((vista.forma === "json" ? vista.cosa.bonito : vista.cosa.texto) + resto, vista.forma === "json")
                        : vista.cosa.texto + resto
                    readonly property bool fija: vista.conColores || vista.forma === "texto" && ["codigo", "json", "svg"].includes(vista.cosa?.clase)
                    osu: fija ? 15 : 19
                    peso: Font.Medium
                    lineHeight: 1.15
                    font.family: fija ? "JetBrainsMono Nerd Font" : Tema.fuente
                }
            }
            BotonAncho {
                id: enlace
                visible: vista.cosa?.clase === "enlace"
                anchors.bottom: parent.bottom
                width: Math.min(280, parent.width)
                texto: "Abrir en el navegador"
                tono: Tema.girar("#3d7fb8")
                activeFocusOnTab: false
                onPulsado: vista.v.datos.abrirEnlace(vista.cosa)
            }
        }
        BarraScroll {
            visible: hoja.visible && rec.maximo > 0
            anchors.fill: parent
            conRiel: false
            inclinacion: 0
            grosor: 5
            desde: 16
            largo: caja.height
            base: caja.x + caja.width + 6
            parte: hoja.height / Math.max(1, letras.height)
            avance: rec.valor / Math.max(1, rec.maximo)
            activa: false
        }
    }
}
