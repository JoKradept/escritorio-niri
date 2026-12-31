import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.nucleo

// Lo que suena: la tarjeta "Now playing" de osu! (400 x 130), suelta bajo el reproductor de la barra. La portada de
// fondo oscurecida, titulo y artista al centro, los botones sobre una franja negra y la barra amarilla
// de la cancion, que engorda con el raton. El boton de la lista abre los reproductores y el volumen.
Cajon {
    id: panel
    forma: "suelta"

    property var reproductores: []
    property var reproductor: null
    signal elegir(string dbusName)

    readonly property color amarillo: "#ffcc22"
    property bool conLista: false
    Component.onCompleted: conLista = reproductores.length > 1
    readonly property bool varios: reproductores.length > 1
    onVariosChanged: conLista = varios

    // La posicion no avisa sola: se pregunta seguido mientras la ventanita esta abierta.
    Timer {
        running: panel.reproductor?.isPlaying ?? false
        interval: 250
        repeat: true
        onTriggered: panel.reproductor.positionChanged()
    }
    function tiempo(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: 130
        Forma { anchors.fill: parent; inclinacion: 0; radius: 5; sombra: true; color: "#171a1c" }
        // Sin portada: triangulos, como el fondo de fabrica del juego.
        Rectangle {
            anchors.fill: parent
            radius: 5
            visible: portada.opacity < 1
            gradient: Gradient {
                GradientStop { position: 0; color: "#8a3563" }
                GradientStop { position: 1; color: "#3d2347" }
            }
            Triangulos { anchors.fill: parent; radio: 5; semilla: panel.reproductor?.trackTitle ?? "musica"; cantidad: 12; tono: Qt.rgba(1, 1, 1, 0.09); mover: true }
        }
        ClippingRectangle {
            anchors.fill: parent
            radius: 5
            color: "transparent"
            Image {
                id: portada
                anchors.fill: parent
                source: panel.reproductor?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 800
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 400 } }
                Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.42) }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 55; color: Qt.rgba(0, 0, 0, 0.5) }
        }
        Item {      // fuera del recorte: lo que se mueve ahi dentro se dibuja dos veces
            anchors.fill: parent

            Marquesina {
                x: 15
                width: parent.width - 30
                y: 40 - height
                texto: panel.reproductor ? panel.reproductor.trackTitle || "Sin título" : "No hay nada sonando"
                osu: 25
            }
            Marquesina {
                x: 15
                width: parent.width - 30
                y: 45
                texto: panel.reproductor ? panel.reproductor.trackArtist || panel.reproductor.identity || "" : ""
                osu: 15
                peso: Font.Bold
            }

            Item {
                id: botones
                y: 75
                width: parent.width
                height: 45
                Row {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    BotonMusica {
                        icono: "󰒟"; texto: "Aleatorio"
                        visible: panel.reproductor?.shuffleSupported ?? false
                        activo: panel.reproductor?.shuffle ?? false
                        onPulsado: panel.reproductor.shuffle = !panel.reproductor.shuffle
                    }
                    BotonMusica {
                        icono: panel.reproductor?.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"; texto: "Repetir"
                        visible: panel.reproductor?.loopSupported ?? false
                        activo: (panel.reproductor?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
                        onPulsado: {
                            const s = panel.reproductor.loopState;
                            panel.reproductor.loopState = s === MprisLoopState.None ? MprisLoopState.Playlist
                                                        : s === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
                        }
                    }
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 5
                    BotonMusica {
                        anchors.verticalCenter: parent.verticalCenter
                        icono: "󰒮"; texto: "Anterior"
                        enabled: panel.reproductor?.canGoPrevious ?? false
                        onPulsado: panel.reproductor.previous()
                    }
                    BotonMusica {
                        anchors.verticalCenter: parent.verticalCenter
                        lado: 42; tam: "enorme"
                        icono: panel.reproductor?.isPlaying ? "󰏦" : "󰐌"; texto: panel.reproductor?.isPlaying ? "Pausa" : "Reproducir"
                        enabled: panel.reproductor?.canTogglePlaying ?? false
                        onPulsado: panel.reproductor.togglePlaying()
                    }
                    BotonMusica {
                        anchors.verticalCenter: parent.verticalCenter
                        icono: "󰒭"; texto: "Siguiente"
                        enabled: panel.reproductor?.canGoNext ?? false
                        onPulsado: panel.reproductor.next()
                    }
                }
                BotonMusica {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    icono: "󰍜"; texto: "Reproductores y volumen"
                    activo: panel.conLista
                    onPulsado: panel.conLista = !panel.conLista
                }
            }

            // La barra de la cancion: 5 de alto, 10 con el raton encima.
            Item {
                id: avance
                visible: (panel.reproductor?.lengthSupported ?? false) && panel.reproductor.length > 0
                anchors.bottom: parent.bottom
                width: parent.width
                height: 10
                readonly property bool movible: panel.reproductor?.canSeek ?? false
                property real pedida: -1
                readonly property real parte: pedida >= 0 ? pedida : Math.max(0, Math.min(1, (panel.reproductor?.position ?? 0) / Math.max(1, panel.reproductor?.length ?? 1)))
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: lleva.containsMouse || lleva.pressed ? 10 : 5
                    Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                    color: Tema.alfa("#cc6600", 0.5)
                    Rectangle { width: parent.width * avance.parte; height: parent.height; color: panel.amarillo }
                }
                MouseArea {
                    id: lleva
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: avance.movible ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onPressed: m => { if (avance.movible) avance.pedida = Math.max(0, Math.min(1, m.x / width)); }
                    onPositionChanged: m => { if (pressed && avance.movible) avance.pedida = Math.max(0, Math.min(1, m.x / width)); }
                    onReleased: { if (avance.pedida >= 0) panel.reproductor.position = avance.pedida * panel.reproductor.length; avance.pedida = -1; }
                }
                Globo { visible: lleva.containsMouse || lleva.pressed; texto: panel.tiempo(avance.parte * (panel.reproductor?.length ?? 0)) + " / " + panel.tiempo(panel.reproductor?.length ?? 0) }
            }
        }
    }

    // La lista (PlaylistOverlay): gris parejo, un renglon por reproductor; el elegido, en amarillo.
    Item {
        Layout.fillWidth: true
        Layout.topMargin: 10 * abre.valor
        visible: abre.valor > 0.01
        opacity: Math.max(0, Math.min(1, abre.valor))
        implicitHeight: (lista.implicitHeight + 20) * Math.max(0, abre.valor)
        clip: true
        Resorte { id: abre; meta: panel.conLista ? 1 : 0; respuesta: 0.3; freno: 1 }
        Rectangle { anchors.fill: parent; radius: 5; color: "#333333" }
        ColumnLayout {
            id: lista
            y: 10
            width: parent.width
            spacing: 2
            Letra { visible: panel.reproductores.length === 0; Layout.leftMargin: 15; text: "Ningún reproductor abierto"; osu: 16; tono: "#999999" }
            Repeater {
                model: panel.reproductores
                Item {
                    id: fila
                    required property var modelData
                    readonly property real inclinacion: 0
                    readonly property bool suya: modelData === panel.reproductor
                    Layout.fillWidth: true
                    implicitHeight: 28
                    Rectangle { anchors.fill: parent; color: Qt.rgba(1, 1, 1, toque.containsMouse ? 0.06 : 0) }
                    Row {
                        x: 15
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Letra {
                            width: Math.min(implicitWidth, fila.width - quien.implicitWidth - 76)
                            text: fila.modelData.trackTitle || "Sin título"
                            osu: 16
                            tono: fila.suya ? panel.amarillo : "#ffffff"
                            elide: Text.ElideRight
                        }
                        Letra { id: quien; anchors.verticalCenter: parent.verticalCenter; text: fila.modelData.identity || fila.modelData.dbusName; osu: 14; peso: Font.Bold; tono: "#999999" }
                    }
                    Suena { target: toque }
                    MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.elegir(fila.modelData.dbusName) }
                    BotonMusica {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        lado: 26
                        icono: fila.modelData.isPlaying ? "󰏤" : "󰐊"; texto: fila.modelData.isPlaying ? "Pausa" : "Reproducir"
                        activo: fila.modelData.isPlaying
                        enabled: fila.modelData.canTogglePlaying
                        onPulsado: fila.modelData.togglePlaying()
                    }
                    activeFocusOnTab: true
                    Keys.onPressed: e => Tema.tecla(e, fila, () => panel.elegir(fila.modelData.dbusName))
                    Enfoque {}
                }
            }
            RenglonBarra {
                visible: panel.reproductor?.volumeSupported ?? false
                Layout.topMargin: 6
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                texto: "Volumen"
                predeterminado: 1
                valor: panel.reproductor?.volume ?? 0
                onMovido: v => { if (panel.reproductor) panel.reproductor.volume = v; }
            }
        }
    }
}
