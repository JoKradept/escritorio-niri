import QtQuick
import qs.nucleo

// Un indicador que cambia de lugar y de ancho: la raya de las pestanas. Segmentos y Pestanas.
//   Orillas { id: o; izqMeta: ...; derMeta: ... }      x: o.izq; width: o.ancho
QtObject {
    id: orillas

    property real izqMeta: 0
    property real derMeta: 0
    property bool animar: true
    readonly property real izq: a.valor
    readonly property real der: b.valor
    readonly property real ancho: Math.max(0, b.valor - a.valor)

    readonly property Resorte a: Resorte {
        meta: orillas.izqMeta
        animar: orillas.animar
    }
    readonly property Resorte b: Resorte {
        meta: orillas.derMeta
        animar: orillas.animar
    }
}
