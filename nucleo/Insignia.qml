import QtQuick
import qs.nucleo

// Insignia solida estilo osu! ("CLASIFICADO", "★ 5,94"): fondo del tono, texto oscuro
// en negrita. `mayusculas` para las de estado.
Item {
    id: insignia

    property string texto: ""
    property string icono: ""
    property color tono: Tema.lima
    property bool mayusculas: false
    property bool recta: false              // pildora sin inclinar, como las del carrusel de osu!
    property color tonoTexto: Tema.textoSobreColor

    // Rectas: las de estado (BeatmapSetOnlineStatusPill) y las de estrellas (StarRatingDisplay).
    // Las de estrellas solo crecen en margen: la letra y el icono miden lo mismo en las dos alturas.
    readonly property real k: Math.min(1, height / 15.9)
    implicitWidth: fila.implicitWidth + (!recta ? 16 : mayusculas ? 8 : (height > 17 ? 16 : 14) * k)
    implicitHeight: 20

    Forma {
        anchors.fill: parent
        inclinacion: insignia.recta ? 0 : Tema.inclinacion
        radius: height / 2
        color: insignia.tono
    }
    Row {
        id: fila
        anchors.centerIn: parent
        spacing: insignia.recta ? 3 * insignia.k : 4
        Item {
            visible: insignia.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: insignia.recta ? 8 * insignia.k : elIcono.width
            height: elIcono.height
            Icono {
                id: elIcono
                anchors.centerIn: parent
                text: insignia.icono
                tam: "chico"
                scale: insignia.recta ? 0.72 * insignia.k : Math.min(1, insignia.height / 18)      // el dibujo llena 6 decimos de su letra
                tono: insignia.tonoTexto
            }
        }
        Texto {
            anchors.verticalCenter: parent.verticalCenter
            text: insignia.mayusculas ? insignia.texto.toUpperCase() : insignia.texto
            tipo: "mini"
            width: insignia.recta && !insignia.mayusculas ? Math.max(25 * insignia.k, implicitWidth) : implicitWidth
            horizontalAlignment: Text.AlignHCenter
            font.weight: Font.Black
            font.pixelSize: !insignia.recta ? Tema.tipos.mini.tam : Tema.letraOsu(insignia.mayusculas ? insignia.height - 1 : 14.4 * insignia.k)
            font.letterSpacing: insignia.recta ? -0.45 : insignia.mayusculas ? 0.3 : 0
            tono: insignia.tonoTexto
        }
    }
}
