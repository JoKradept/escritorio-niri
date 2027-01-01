import QtQuick

// Un brinco del icono de BotonMenu (MainMenuButton de osu!): un segundo.
ParallelAnimation {
    id: brinco
    required property Item glifo
    property real giro
    NumberAnimation { target: brinco.glifo; property: "giro"; to: brinco.giro; duration: 1000; easing.type: Easing.InOutSine }
    SequentialAnimation {
        ParallelAnimation {
            NumberAnimation { target: brinco.glifo; property: "sube"; to: -10; duration: 500; easing.type: Easing.OutQuad }
            NumberAnimation { target: brinco.glifo; property: "alto"; to: 1.2; duration: 500; easing.type: Easing.OutQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: brinco.glifo; property: "sube"; to: 0; duration: 500; easing.type: Easing.InQuad }
            NumberAnimation { target: brinco.glifo; property: "alto"; to: 1.08; duration: 500; easing.type: Easing.InQuad }
        }
    }
}
