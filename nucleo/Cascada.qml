import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Cascada: lo que va dentro (Tramos, sobre todo) cae por una sola diagonal, como un
// paralelogramo grande: cada pieza se corre a la izquierda segun que tan abajo empieza.
// `abre` 0..1 (lo anima quien la muestra): los Tramos se destapan uno tras otro hacia abajo.
// `altoFinal`: el alto ya abierto, para medir la ventana una sola vez.
ColumnLayout {
    id: cascada

    property real abre: 1
    readonly property real k: Tema.inclinacion
    readonly property real escalon: 0.3        // cuanto espera cada tramo al anterior
    spacing: 10

    readonly property var visibles: Array.from(children).filter(c => c.visible && c.delegate === undefined)
    readonly property real altoFinal: visibles.reduce((s, c) => s + (c.esTramo ? c.altoLleno : c.implicitHeight), 0)
                                      + spacing * Math.max(0, visibles.length - 1)

    function paso(c) {
        const i = Math.max(0, visibles.indexOf(c));
        const t = abre * (1 + escalon * Math.max(0, visibles.length - 1));
        return Math.max(0, Math.min(1, t - escalon * i));
    }
    Component { id: correr; Translate { property Item pieza; x: -cascada.k * pieza.y } }
    property var hechos: []
    function preparar() {
        for (const c of children) {
            if (hechos.includes(c) || c.delegate !== undefined) continue;
            hechos.push(c);
            c.transform = [correr.createObject(c, { pieza: c })];
            if (c.esTramo === true) c.crece = Qt.binding(() => cascada.paso(c));
            else c.opacity = Qt.binding(() => cascada.paso(c));
        }
    }
    onChildrenChanged: preparar()
    Component.onCompleted: preparar()
}
