import QtQuick
import qs.nucleo

// Un indicador que se mueve por sus dos orillas: la de adelante sale primero y la de atras
// la alcanza, asi que se estira en el camino. Interruptor, Segmentos y Pestanas.
//   Orillas { id: o; izqMeta: ...; derMeta: ... }      x: o.izq; width: o.ancho
QtObject {
    id: orillas

    property real izqMeta: 0
    property real derMeta: 0
    property bool animar: true
    property real adelante: 0.2             // respuesta de la orilla que va al frente
    property real atras: 0.34
    readonly property real izq: a.valor
    readonly property real der: b.valor
    readonly property real ancho: Math.max(0, b.valor - a.valor)

    readonly property Resorte a: Resorte {
        meta: orillas.izqMeta
        animar: orillas.animar
        freno: 0.82
        onMetaChanged: respuesta = meta > valor ? orillas.atras : orillas.adelante
    }
    readonly property Resorte b: Resorte {
        meta: orillas.derMeta
        animar: orillas.animar
        freno: 0.82
        onMetaChanged: respuesta = meta > valor ? orillas.adelante : orillas.atras
    }
}
