import QtQuick
import qs.nucleo

// Entrada y salida de una tarjeta del carrusel de osu!: nace donde esta la de arriba y baja a su lugar mientras
// aparece (400 ms); al quitarse se corre 100 a la derecha y se va en 150.
QtObject {
    id: traslado
    property bool fuera: false
    property real desde: 0          // cuanto le falta para llegar a su lugar
    property real entra: 0
    property real sale: 0
    property real corrida: 0
    readonly property real opacidad: entra * (1 - sale)
    function nacer(distancia) { desde = distancia; llega.restart(); }
    onFueraChanged: if (fuera) seVa.restart(); else { seVa.stop(); sale = 0; corrida = 0; }

    readonly property ParallelAnimation llega: ParallelAnimation {
        NumberAnimation { target: traslado; property: "desde"; to: 0; duration: Movimiento.ms(500); easing.type: Easing.OutExpo }
        NumberAnimation { target: traslado; property: "entra"; to: 1; duration: Movimiento.ms(400); easing.type: Easing.OutQuint }
    }
    readonly property ParallelAnimation seVa: ParallelAnimation {
        NumberAnimation { target: traslado; property: "sale"; to: 1; duration: Movimiento.ms(150); easing.type: Easing.OutQuint }
        NumberAnimation { target: traslado; property: "corrida"; to: 100; duration: Movimiento.ms(200); easing.type: Easing.OutQuad }
    }
}
