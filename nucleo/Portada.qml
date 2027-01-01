import QtQuick
import qs.nucleo

// Portada del reproductor de osu! (NowPlayingOverlay): al cambiar de cancion la nueva entra de lado empujando a la
// anterior. `sentido`: 1 siguiente, -1 anterior, 0 se cambia sin moverse.
Item {
    id: portada
    property string fuente: ""
    property int sentido: 1
    property real radio: 5
    readonly property bool lista: (actual ? b : a).status === Image.Ready
    property int actual: 0
    property real avance: 1             // 0: la anterior en su lugar; 1: la nueva
    property int hacia: 0
    clip: avance < 1

    onFuenteChanged: {
        const nueva = actual ? a : b;
        pasa.complete();
        falta = true;
        nueva.source = fuente;      // si ya estaba en memoria, avisa aqui mismo
        if (nueva.status !== Image.Loading) cambiar();
    }
    Component.onCompleted: { a.source = fuente; b.source = ""; actual = 0; }
    property bool falta: false
    function cambiar() {
        if (!falta) return;
        falta = false;
        hacia = sentido;
        sentido = 1;
        actual = 1 - actual;
        if (hacia !== 0 && Movimiento.anima) pasa.restart();
        else fin();
    }
    function fin() { avance = 1; (actual ? a : b).source = ""; }
    NumberAnimation { id: pasa; target: portada; property: "avance"; from: 0; to: 1; duration: Movimiento.ms(500); easing.type: Easing.OutCubic; onFinished: portada.fin() }

    component Cara: Foto {
        property int lugar
        width: portada.width
        height: portada.height
        radio: portada.radio
        sourceSize.width: 800
        x: portada.width * portada.hacia * (lugar === portada.actual ? 1 - portada.avance : -portada.avance)
        visible: status === Image.Ready && (lugar === portada.actual || portada.avance < 1)
        onStatusChanged: if (lugar !== portada.actual && (status === Image.Ready || status === Image.Error)) portada.cambiar()
        Rectangle { anchors.fill: parent; radius: portada.radio; color: Qt.rgba(0, 0, 0, 0.42) }
    }
    Cara { id: a; lugar: 0 }
    Cara { id: b; lugar: 1 }
}
