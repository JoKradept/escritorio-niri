import QtQuick
import Quickshell
import Quickshell.Widgets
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
    implicitWidth: visible ? 232 : 0
    implicitHeight: 42

    Rectangle {
        anchors.fill: parent
        radius: Tema.radioForma
        color: musica.abierta ? "#cd1d47" : Tema.alfa(Tema.texto, zona.containsMouse ? 0.1 : 0)
        Behavior on color { Tinte {} }
    }

    ClippingRectangle {
        id: portada
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        radius: 5
        color: Tema.superficie
        IconImage {
            anchors.fill: parent
            source: musica.reproductor?.trackArtUrl ?? ""
            visible: source != ""
        }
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
    Globo {
        visible: zona.containsMouse && !musica.abierta
        texto: [musica.reproductor?.trackTitle, musica.reproductor?.trackArtist, musica.reproductor?.identity].filter(t => t).join(" · ")
               + (musica.cuantos > 1 ? "\nClic: elegir reproductor (hay " + musica.cuantos + ")" : "")
    }

    Row {
        id: controles
        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        BotonBarra {
            implicitWidth: 28; implicitHeight: 32; tonoReposo: "#ffffff"
            icono: "󰒮"; texto: "Anterior"
            opacity: musica.reproductor?.canGoPrevious ? 1 : 0.35
            onPulsado: if (musica.reproductor?.canGoPrevious) musica.reproductor.previous()
        }
        BotonBarra {
            implicitWidth: 28; implicitHeight: 32; tonoReposo: "#ffffff"
            icono: musica.reproductor?.isPlaying ? "󰏤" : "󰐊"; texto: musica.reproductor?.isPlaying ? "Pausa" : "Reproducir"
            onPulsado: if (musica.reproductor?.canTogglePlaying) musica.reproductor.togglePlaying()
        }
        BotonBarra {
            implicitWidth: 28; implicitHeight: 32; tonoReposo: "#ffffff"
            icono: "󰒭"; texto: "Siguiente"
            opacity: musica.reproductor?.canGoNext ? 1 : 0.35
            onPulsado: if (musica.reproductor?.canGoNext) musica.reproductor.next()
        }
    }
}
