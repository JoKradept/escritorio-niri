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
    readonly property real derecha: v.colIzq + 4        // la orilla derecha, en y = 0

    Item {
        width: parent.width
        height: 146
        transform: Translate { x: entra1.corrida }
        opacity: entra1.opacidad
        Llegada { id: entra1; distancia: -150; dura: 600 }
        Component.onCompleted: entra1.entrar(0)
        Cuna { borde: vista.derecha; y: 20; height: 126 }
        MouseArea { width: vista.derecha - 40; height: parent.height; acceptedButtons: Qt.AllButtons }
        Insignia { x: 12; y: 52; height: 15.5; recta: true; mayusculas: true; tono: vista.tono; tonoTexto: Tema.sobre(vista.tono); texto: vista.clase?.nombre ?? "—" }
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
        LetraSombra { x: 12; y: 71; width: vista.derecha - 70; elide: Text.ElideRight; textFormat: Text.PlainText; text: vista.cosa ? Clases.titulo(vista.cosa) : "Nada elegido"; osu: 32; peso: Font.Medium }
        Row {
            y: 108
            spacing: 2
            DatoCuna {
                conFondo: true
                margen: 12
                pulsable: vista.cosa !== null
                activo: vista.v.fija
                icono: "󰐃"
                texto: activo ? "Fijada" : "Fijar"
                onPulsado: vista.v.fijar()
            }
            Item { width: 5; height: 1 }
            DatoCuna { icono: "󰅐"; letra: 27; texto: vista.cosa ? Clases.hace(vista.cosa.cuando, vista.v.ahora) : "—" }
            Item { width: 5; height: 1 }
            DatoCuna { icono: "󰋊"; texto: vista.cosa ? Clases.peso(vista.cosa.bytes) : "—" }
            Item { width: 5; height: 1 }
            DatoCuna { visible: vista.cosa?.tipo === "texto"; icono: "󰦨"; texto: (vista.cosa?.letras ?? 0) + " letras" }
        }
    }

    // ---- el contenido
    Item {
        id: abajo
        y: 150
        width: parent.width
        height: 588
        visible: vista.cosa !== null
        transform: Translate { x: entra2.corrida }
        opacity: entra2.opacidad
        Llegada { id: entra2; distancia: -150; dura: 600 }
        Component.onCompleted: entra2.entrar(0)
        Cuna { borde: vista.derecha; enY: abajo.y; height: parent.height }
        MouseArea { width: vista.derecha - 100; height: parent.height; acceptedButtons: Qt.AllButtons; onWheel: r => rec.rueda(r) }

        // Lo de adentro va derecho: cabe hasta donde la diagonal es mas angosta.
        Item {
            id: caja
            x: 12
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
                    textFormat: vista.forma === "markdown" ? Text.MarkdownText : vista.conColores || vista.forma === "csv" || vista.forma === "html" ? Text.RichText : Text.PlainText
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    readonly property string resto: vista.cosa?.cortado ? "\n\n… (se copia completo)" : ""
                    text: vista.cosa?.tipo !== "texto" ? "" : vista.forma === "markdown" ? Clases.seguro(vista.cosa.texto) + resto
                        : vista.conColores ? Clases.pintar((vista.forma === "json" ? vista.cosa.bonito : vista.cosa.texto) + resto, vista.forma === "json")
                        : vista.forma === "csv" ? Clases.tabla(vista.cosa.tabla) + resto
                        : vista.forma === "html" ? vista.cosa.limpio + resto
                        : vista.cosa.texto + resto
                    readonly property bool fija: vista.conColores || vista.forma === "texto" && ["codigo", "json", "svg", "csv", "html"].includes(vista.cosa?.clase)
                    osu: fija ? 15 : vista.forma === "csv" ? 16 : 19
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
                tono: "#3d7fb8"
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
