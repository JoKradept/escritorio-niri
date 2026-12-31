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

    implicitWidth: fila.implicitWidth + (height < 16 ? 12 : 16)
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
        spacing: 4
        Icono {
            visible: insignia.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: insignia.icono
            tam: "chico"
            scale: Math.min(1, insignia.height / 18)
            tono: insignia.tonoTexto
        }
        Texto {
            anchors.verticalCenter: parent.verticalCenter
            text: insignia.mayusculas ? insignia.texto.toUpperCase() : insignia.texto
            tipo: "mini"
            font.weight: Font.Black
            font.pixelSize: insignia.height < 16 ? insignia.height * 0.8 : Tema.tipos.mini.tam
            font.letterSpacing: insignia.mayusculas ? 0.3 : 0
            tono: insignia.tonoTexto
        }
    }
}
