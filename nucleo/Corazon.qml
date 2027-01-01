import QtQuick
import qs.nucleo

// El icono de favorita de osu! (HeartIcon de FavouriteButton.cs): se encoge, cambia y regresa con rebote;
// al marcarla salen ocho chispas (el circulo que crece lo dibuja DatoCuna).
Item {
    id: corazon
    property string icono: ""
    property color color: "#ffffff"
    property bool activo: false
    property string visto: icono
    property color tinte: color
    property real letra: 22                 // cada dibujo llena distinto su letra: aqui se iguala a los 18 de osu!
    implicitWidth: 18
    implicitHeight: 18

    onActivoChanged: { cambia.stop(); brote.active = false; cambia.start(); if (activo) brote.active = true; }
    onIconoChanged: if (!cambia.running) visto = icono
    onColorChanged: if (!cambia.running) tinte = color
    SequentialAnimation {
        id: cambia
        NumberAnimation { target: glifo; property: "scale"; to: corazon.activo ? 0.5 : 0.8; duration: Movimiento.ms(100); easing.type: Easing.OutQuad }
        ScriptAction { script: { corazon.visto = corazon.icono; corazon.tinte = corazon.color; } }
        NumberAnimation { target: glifo; property: "scale"; to: 1; duration: Movimiento.ms(500); easing.type: Easing.OutElastic; easing.period: 0.6 }
    }
    Loader {
        id: brote
        anchors.fill: parent
        active: false
        sourceComponent: Item {
            id: flor
            NumberAnimation on opacity { from: 1; to: 1; duration: Movimiento.ms(1600); onFinished: brote.active = false }
            Repeater {
                model: 8
                Rectangle {
                    id: chispa
                    required property int index
                    readonly property real angulo: (index + Math.random() * 0.75) / 8 * Math.PI * 2
                    readonly property real lejos: 9 + Math.random() * 9
                    readonly property int dura: 600 + Math.random() * 400
                    property real distancia: 4.5
                    x: 9 + Math.cos(angulo) * distancia - 1.5
                    y: 9 + Math.sin(angulo) * distancia - 1.5
                    width: 3; height: 3; radius: 1.5
                    color: "#ff66aa"
                    opacity: 0
                    SequentialAnimation {
                        running: true
                        PauseAnimation { duration: Movimiento.ms(100) }
                        ParallelAnimation {
                            NumberAnimation { target: chispa; property: "distancia"; to: chispa.lejos; duration: Movimiento.ms(1300); easing.type: Easing.OutQuint }
                            NumberAnimation { target: chispa; property: "opacity"; from: 0.5; to: 0; duration: Movimiento.ms(chispa.dura); easing.type: Easing.OutQuad }
                            NumberAnimation { target: chispa; property: "scale"; to: 0.5; duration: Movimiento.ms(chispa.dura) }
                        }
                    }
                }
            }
        }
    }
    Icono { id: glifo; anchors.centerIn: parent; text: corazon.visto; font.pixelSize: corazon.letra; tono: corazon.tinte }
}
