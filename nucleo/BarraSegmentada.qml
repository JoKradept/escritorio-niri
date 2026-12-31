import QtQuick
import qs.nucleo

// Grafica de barras con degradado, como "Desglose de valoraciones" en osu!: una barra por
// casilla (p. ej. valoraciones 1..10), cada una con su color del degradado `desde` → `hasta`.
// Sin datos (o en 0) solo se ve la rayita de la base. `valores`: numeros crudos; se escala
// al mayor, o a `tope` si se pone. `rotulo(i)`: lo que dice el globo de cada barra.
Item {
    id: barra

    property var valores: []
    property int cantidad: valores.length > 0 ? valores.length : 10
    property color desde: Qt.darker(Tema.azul, 1.6)
    property color hasta: Qt.lighter(Tema.azul, 1.2)
    property real grosor: 4             // alto de la rayita de la base
    property real separacion: 4

    implicitWidth: 220
    implicitHeight: 50

    property real tope: 0               // 0: el mayor
    property bool animar: true          // false: un historial que se recorre no debe bailar
    property var rotulo: null
    readonly property real maximo: {
        if (tope > 0) return tope;
        let m = 0;
        for (let i = 0; i < valores.length; i++) m = Math.max(m, valores[i] || 0);
        return m || 1;
    }
    // Al aparecer suben en ola, de izquierda a derecha. `repetir()` la repite.
    function repetir() { ola.repetir(); }
    Ola { id: ola; cantidad: barra.cantidad }

    // Dato bajo el raton. `etiquetas` (opcional): nombre de cada casilla.
    property var etiquetas: []
    readonly property int casilla: zona.containsMouse ? Math.max(0, Math.min(cantidad - 1, Math.floor(zona.mouseX / width * cantidad))) : -1

    function mezcla(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }

    Row {
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: barra.separacion
        Repeater {
            model: barra.cantidad
            Rectangle {
                id: columna
                required property int index
                readonly property real valor: (barra.valores[index] || 0) / barra.maximo
                readonly property real t: barra.cantidad > 1 ? index / (barra.cantidad - 1) : 1
                anchors.bottom: parent.bottom
                width: (barra.width - barra.separacion * (barra.cantidad - 1)) / barra.cantidad
                height: Math.max(barra.grosor, alza.valor * barra.height * ola.en(index))
                radius: Math.min(width, barra.grosor) / 2
                color: barra.mezcla(barra.desde, barra.hasta, t)
                opacity: barra.casilla < 0 || barra.casilla === index ? 1 : 0.45
                Behavior on opacity { Fundido {} }
                Resorte { id: alza; meta: Math.min(1, columna.valor); tipo: "suave"; animar: barra.animar }
            }
        }
    }

    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    Globo {
        visible: barra.casilla >= 0 && barra.valores.length > 0
        arriba: true
        x: (barra.casilla + 0.5) * barra.width / barra.cantidad - width / 2
        texto: barra.casilla < 0 ? "" : barra.rotulo ? barra.rotulo(barra.casilla) : (barra.etiquetas[barra.casilla] ?? (barra.casilla + 1)) + ": " + (barra.valores[barra.casilla] ?? 0)
    }
}
