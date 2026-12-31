import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Columna de la paleta, en paralelogramo: encabezado de color arriba y el cuerpo debajo con sus
// tarjetas (Muestra), que bajan por la diagonal. Cada tarjeta se corre de lado segun donde
// EMPIEZA (no su centro): si una crece hacia abajo, ella no se mueve; solo lo de abajo sigue la
// diagonal. Se desplaza con la rueda; la barra de scroll va inclinada.
// Sale por la izquierda k * alto: quien la acomoda deja ese margen (`sobra`).
Item {
    id: columna
    property string titulo: ""
    property string icono: ""
    property color tono: Tema.acento
    property int ancho: 400
    default property alias contenido: lista.data

    readonly property real k: Tema.inclinacion
    readonly property int altoCabeza: 36
    readonly property int hueco: 8
    readonly property real yCuerpo: altoCabeza + hueco
    readonly property real sobra: k * height

    Layout.preferredWidth: ancho
    Layout.fillHeight: true

    // ---- encabezado: su orilla de abajo sigue la misma diagonal que el cuerpo
    Forma {
        id: cabeza
        x: columna.k * (columna.yCuerpo - columna.altoCabeza / 2)
        width: parent.width
        height: columna.altoCabeza
        radius: Tema.radioForma
        color: columna.tono
        Triangulos {
            anchors.fill: parent
            radio: parent.radius
            sesgo: columna.k      // la Forma inclina lo que lleva dentro
            semilla: columna.titulo
            tono: Tema.alfa(Qt.darker(columna.tono, 1.35), 0.75)
            mover: true
        }
    }
    Row {
        x: cabeza.x + 18
        y: (columna.altoCabeza - height) / 2
        spacing: 8
        Icono { text: columna.icono; tono: Tema.textoSobreColor; anchors.verticalCenter: parent.verticalCenter }
        Texto { text: columna.titulo; tipo: "columna"; anchors.verticalCenter: parent.verticalCenter }
    }

    // ---- cuerpo
    Item {
        id: cuerpo
        y: columna.yCuerpo
        width: parent.width
        height: parent.height - y
        // Recorrido de lado a la altura `y` del cuerpo: su orilla de arriba queda en x = 0.
        function recorrido(y) { return -columna.k * y; }

        Forma {
            x: -columna.k * height / 2
            width: parent.width
            height: parent.height
            radius: Tema.radioForma
            color: Qt.tint(Tema.fondo, Tema.alfa(Tema.superficie, 0.35))
        }

        Recorrido { id: rec; maximo: Math.max(0, lista.implicitHeight + 2 * cuerpo.margen - vista.height) }
        readonly property int margen: 10
        Timer { id: calma; interval: 600; onTriggered: barra.activa = false }

        // Rueda: va debajo de las tarjetas, asi lo que usa la rueda (perillas, deslizadores) la
        // recibe primero; lo demas la deja pasar hasta aqui. Con Shift es para ir de lado.
        MouseArea {
            x: -columna.k * cuerpo.height
            width: cuerpo.width + columna.k * cuerpo.height
            height: cuerpo.height
            acceptedButtons: Qt.NoButton
            // Solo dentro del paralelogramo (y la barra de scroll): fuera de el, la rueda es de la
            // columna vecina.
            containmentMask: QtObject {
                function contains(p: point): bool {
                    const izquierda = -columna.k * p.y + columna.k * cuerpo.height;   // en coordenadas de este MouseArea
                    return p.y >= 0 && p.y <= cuerpo.height && p.x >= izquierda - 4 && p.x <= izquierda + cuerpo.width + 4;
                }
            }
            onWheel: w => {
                if (w.modifiers & Qt.ShiftModifier) { w.accepted = false; return; }
                rec.rueda(w);
                barra.activa = true;
                calma.restart();
            }
        }

        // Mas ancha que el cuerpo por la izquierda: solo se recorta arriba y abajo.
        Flickable {
            id: vista
            readonly property real holgura: columna.k * cuerpo.height + 12
            x: -holgura
            width: cuerpo.width + holgura
            height: cuerpo.height
            contentHeight: lista.implicitHeight + 2 * cuerpo.margen
            contentY: rec.valor
            interactive: false
            clip: true

            ColumnLayout {
                id: lista
                x: vista.holgura + cuerpo.margen
                y: cuerpo.margen
                width: cuerpo.width - 2 * cuerpo.margen - 14      // 14: la barra de scroll
                spacing: 12

                // Cada tarjeta se corre segun donde empieza, a la vista (sube y baja con el scroll).
                property var hechas: []
                function acomodar() {
                    for (const c of children) {
                        if (hechas.includes(c)) continue;
                        const t = Qt.createQmlObject("import QtQuick; Translate {}", c);
                        t.x = Qt.binding(() => cuerpo.recorrido(lista.y + c.y - vista.contentY));
                        c.transform = [t];
                        hechas.push(c);
                    }
                }
                onChildrenChanged: acomodar()
                Component.onCompleted: acomodar()
            }
        }

        // Barra de scroll inclinada: riel y pulgar por la misma diagonal.
        BarraScroll {
            id: barra
            visible: rec.maximo > 0
            anchors.fill: parent
            grosor: 5
            desde: cuerpo.margen
            largo: cuerpo.height - 2 * cuerpo.margen
            base: cuerpo.width - cuerpo.margen - 2.5
            recorrido: y => cuerpo.recorrido(y)
            parte: vista.height / Math.max(1, vista.contentHeight)
            avance: rec.valor / Math.max(1, rec.maximo)
        }
    }
}
