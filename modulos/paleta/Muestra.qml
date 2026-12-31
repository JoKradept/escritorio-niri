import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Tarjeta de la paleta, en paralelogramo: el nombre (componente + tipo, «Selector flotante»), una
// nota opcional y el componente. Su orilla de arriba queda fija: si crece, se alarga hacia abajo
// por la diagonal y lo de adentro no se corre de lado. Cada fila de adentro sigue la orilla
// izquierda segun donde empieza.
Item {
    id: muestra
    property string nombre: ""
    property string nota: ""
    default property alias contenido: caja.data

    readonly property real k: Tema.inclinacion
    readonly property int relleno: 16
    // Corrimiento de una fila que empieza a la altura `y` de la tarjeta.
    function recorrido(y) { return -k * y; }

    Layout.fillWidth: true
    implicitHeight: caja.y + caja.implicitHeight + 14

    // La Forma se inclina sobre su centro: se corre para que la orilla de arriba quede en [0, ancho].
    Forma {
        x: -muestra.k * height / 2
        width: parent.width
        height: parent.height
        radius: Tema.radio
        color: Tema.alfa(Tema.superficie, 0.55)
        border.width: 1
        border.color: Tema.alfa(Tema.borde, 0.35)
    }
    Texto {
        id: nombreMuestra
        x: muestra.relleno + muestra.recorrido(y + height / 2)
        y: 10
        width: parent.width - 2 * muestra.relleno
        text: muestra.nombre
        tipo: "seccion"
        elide: Text.ElideRight
    }
    Texto {
        id: notaMuestra
        visible: muestra.nota !== ""
        x: muestra.relleno + muestra.recorrido(y)
        anchors.top: nombreMuestra.bottom
        width: parent.width - 2 * muestra.relleno - 10
        text: muestra.nota
        tipo: "detalle"
        wrapMode: Text.Wrap
    }
    ColumnLayout {
        id: caja
        x: muestra.relleno + 6
        y: (muestra.nota !== "" ? notaMuestra.y + notaMuestra.height : nombreMuestra.y + nombreMuestra.height) + 10
        // Mas angosta que la tarjeta: las filas altas no se salen por la orilla derecha inclinada.
        width: parent.width - 2 * muestra.relleno - 30
        spacing: 8

        property var hechas: []
        function acomodar() {
            for (const c of children) {
                if (hechas.includes(c)) continue;
                const t = Qt.createQmlObject("import QtQuick; Translate {}", c);
                t.x = Qt.binding(() => (c.corrida ?? 0) + muestra.recorrido(caja.y + c.y));
                c.transform = [t];
                hechas.push(c);
            }
        }
        onChildrenChanged: acomodar()
        Component.onCompleted: acomodar()
    }
}
