import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.nucleo

// Lo que suena, en la barra: portada, titulo y artista, y anterior / pausa / siguiente.
// El clic en la portada o el titulo (`abrir`) saca la tarjeta con todo (Reproduciendo). Sin nada abierto no se ve.
Item {
    id: musica

    property var reproductor: null
    property int cuantos: 0
    property bool abierta: false            // su tarjeta esta a la vista
    signal abrir

    visible: reproductor !== null
    implicitWidth: visible ? 268 : 0
    implicitHeight: 40

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 6
        color: musica.abierta ? "#cd1d47" : Tema.alfa("#ffffff", zona.containsMouse ? 0.24 : 0)
        Behavior on color { ColorAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
    }

    Foto {
        id: portada
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        radio: 5
        color: Tema.superficie
        source: musica.reproductor?.trackArtUrl ?? ""
        sourceSize: Qt.size(30, 30)
        Icono {
            anchors.centerIn: parent
            visible: !(musica.reproductor?.trackArtUrl)
            text: "󰝚"
            tono: Tema.rosa
        }
    }

    Column {
        anchors.left: portada.right
        anchors.leftMargin: 8
        anchors.right: controles.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        Texto {
            width: parent.width
            text: musica.reproductor?.trackTitle || musica.reproductor?.identity || ""
            tipo: "control"
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Texto {
            width: parent.width
            text: musica.reproductor?.trackArtist || musica.reproductor?.identity || ""
            tipo: "mini"
            elide: Text.ElideRight
        }
    }
    Suena { target: zona }
    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: musica.abrir()
    }
    RotuloArriba {
        mostrar: zona.containsMouse && !musica.abierta
        titulo: musica.reproductor?.trackTitle || musica.reproductor?.identity || ""
        detalle: [musica.reproductor?.trackArtist, musica.reproductor?.identity, musica.cuantos > 1 ? "clic para elegir entre " + musica.cuantos : ""].filter(t => t && t !== titulo).join(" · ")
    }

    Row {
        id: controles
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        BotonArriba {
            icono: "󰒮"; texto: "anterior"
            opacity: musica.reproductor?.canGoPrevious ? 1 : 0.35
            onPulsado: if (musica.reproductor?.canGoPrevious) musica.reproductor.previous()
        }
        BotonArriba {
            icono: musica.reproductor?.isPlaying ? "󰏤" : "󰐊"; texto: musica.reproductor?.isPlaying ? "pausa" : "reproducir"
            onPulsado: if (musica.reproductor?.canTogglePlaying) musica.reproductor.togglePlaying()
        }
        BotonArriba {
            icono: "󰒭"; texto: "siguiente"
            opacity: musica.reproductor?.canGoNext ? 1 : 0.35
            onPulsado: if (musica.reproductor?.canGoNext) musica.reproductor.next()
        }
    }
}
