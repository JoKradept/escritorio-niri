import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Columna estilo osu!: encabezado de color solido y cuerpo oscuro, inclinados como una
// sola pieza. Las filas del contenido se recorren siguiendo la diagonal.
//   Seccion { titulo: "Salida"; tono: Tema.azul; ...contenido... }
// Con `estirar`, el cuerpo llena el alto disponible (columnas lado a lado del mismo alto).
// `sobra`: cuanto sale la columna por cada lado; el que la acomoda deja ese margen.
ColumnLayout {
    id: seccion

    property string titulo: ""
    property string icono: ""
    property color tono: Tema.acento
    property bool estirar: false
    property alias accesorios: accesorios.data
    default property alias contenido: cuerpo.data

    readonly property real k: Tema.inclinacion
    readonly property real altoCuerpo: caja.height
    // Recorrido horizontal de un punto a la altura `y` (medida desde arriba del cuerpo).
    function recorrido(y) { return -k * (y - altoCuerpo / 2); }
    readonly property real sobra: k * (altoCuerpo / 2 + espacio + altoEncabezado)

    readonly property int altoEncabezado: 34
    readonly property int espacio: 0
    // El encabezado se asoma por detras del cuerpo (como osu!): esto queda escondido debajo.
    readonly property int solape: 16

    // Recien aparecida: las Opciones de adentro entran en cascada. Despues ya no, para que no
    // se repita cada vez que cambia la lista (p. ej. al abrirse una app con sonido).
    property bool recien: true
    Timer { interval: 400; running: true; onTriggered: seccion.recien = false }

    Layout.fillWidth: true
    spacing: espacio

    // ---- encabezado (sigue la diagonal del cuerpo)
    Item {
        Layout.fillWidth: true
        implicitHeight: seccion.altoEncabezado
        transform: Translate { x: seccion.recorrido(-seccion.espacio - seccion.altoEncabezado / 2) }

        // Mas alto que el encabezado: la parte de abajo queda detras del cuerpo. Se corre a
        // la izquierda para seguir la misma diagonal (la Forma se inclina sobre su centro).
        Forma {
            x: -seccion.k * seccion.solape / 2
            width: parent.width
            height: parent.height + seccion.solape
            color: seccion.tono

            // Triangulos de osu!, en un tono mas oscuro.
            Triangulos {
                anchors.fill: parent
                radio: parent.radius
                sesgo: seccion.k      // la Forma inclina lo que lleva dentro
                semilla: seccion.titulo
                tono: Tema.alfa(Qt.darker(seccion.tono, 1.35), 0.75)
                mover: true
            }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 22
            anchors.rightMargin: Tema.hueco + 2
            spacing: 8
            Icono {
                visible: seccion.icono !== ""
                text: seccion.icono
                tono: Tema.textoSobreColor
            }
            Texto {
                Layout.fillWidth: true
                text: seccion.titulo
                tipo: "columna"
            }
            RowLayout {
                id: accesorios
                spacing: Tema.hueco
                onChildrenChanged: Tema.heredarRadio(accesorios, () => Tema.radioForma, () => seccion.altoEncabezado)
                Component.onCompleted: Tema.heredarRadio(accesorios, () => Tema.radioForma, () => seccion.altoEncabezado)
            }
        }
    }

    // ---- cuerpo (se desplaza con la rueda si el contenido no cabe)
    Item {
        id: caja
        z: 1                    // encima del encabezado
        Layout.fillWidth: true
        Layout.fillHeight: seccion.estirar
        implicitHeight: cuerpo.implicitHeight + 2 * margen
        // Mismo hueco arriba, abajo, a los lados y entre filas (como las columnas de osu!).
        readonly property int margen: Tema.huecoColumna
        readonly property bool desborda: cuerpo.implicitHeight + 2 * margen > height + 1

        // Relieve de dos capas como los botones con relieve: afuera degradado (normal arriba,
        // claro abajo) y adentro el cuerpo con un hueco; radio de adentro = de afuera - hueco.
        Relieve {
            id: relieveCaja
            anchors.fill: parent
            // Suave: casi no se nota, como en osu!. Opaco: si no, se veria el encabezado de atras.
            arriba: Qt.tint(Tema.fondo, Tema.alfa(Tema.superficie, 0.5))
            abajo: Qt.tint(Tema.fondo, Tema.alfa(Tema.degradadoRelieve(false), 0.55))
        }
        Forma {
            anchors.fill: parent
            anchors.margins: Tema.huecoRelieve
            radius: Tema.radioDentro(relieveCaja.radius, Tema.huecoRelieve)
            color: Qt.tint(Tema.fondo, Tema.alfa(Tema.superficie, 0.45))
        }

        // Mas ancho que la caja: asi solo se recorta arriba y abajo, no los lados inclinados.
        // La rueda solo cuenta dentro de la caja: la vista es mas ancha que la caja (para no
        // recortar el contenido inclinado) y se metia encima de las columnas vecinas.
        // La zona de la rueda es el mismo paralelogramo que se ve (no el rectangulo de la caja).
        MouseArea {
            id: rueda
            readonly property real holgura: seccion.k * caja.height / 2 + 2
            x: -holgura
            width: caja.width + 2 * holgura
            height: caja.height
            acceptedButtons: Qt.NoButton
            enabled: caja.desborda
            containmentMask: QtObject {
                function contains(p: point): bool {
                    const x = p.x - rueda.holgura - seccion.k * (caja.height / 2 - p.y);
                    return p.y >= 0 && p.y <= caja.height && x >= 0 && x <= caja.width;
                }
            }
            onWheel: r => { rec.rueda(r); vista.desplazando = true; calma.restart(); }
        }
        // El teclado llego a una fila que no se ve: se desplaza hasta ella (lo llama Enfoque).
        function mostrar(it) {
            const y = it.mapToItem(cuerpo, 0, 0).y + cuerpo.y;
            const alto = vista.height;
            if (y < rec.meta) rec.meta = rec.sujetar(y - caja.margen);
            else if (y + it.height > rec.meta + alto) rec.meta = rec.sujetar(y + it.height - alto + caja.margen);
        }
        Recorrido {
            id: rec
            maximo: Math.max(0, vista.contentHeight - vista.height)
            onMaximoChanged: if (meta > maximo) meta = maximo     // la lista se acorto
        }
        Timer { id: calma; interval: 600; onTriggered: vista.desplazando = false }

        Flickable {
            id: vista
            readonly property real holgura: seccion.k * caja.height / 2 + 24
            property bool desplazando: false
            contentY: rec.valor
            x: -holgura
            y: caja.margen / 2
            width: caja.width + 2 * holgura
            height: caja.height - caja.margen
            contentWidth: width
            contentHeight: cuerpo.implicitHeight + caja.margen
            clip: true
            interactive: false     // la rueda la maneja el MouseArea de la caja
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: cuerpo
                x: vista.holgura + caja.margen
                y: caja.margen / 2
                width: caja.width - 2 * caja.margen - (caja.desborda ? barra.reserva : 0)
                spacing: caja.margen

                // Cada fila se recorre segun su altura visible para seguir el borde inclinado.
                property var hechos: []
                function acomodar() {
                    for (const hijo of children) {
                        if (hechos.includes(hijo)) continue;
                        const t = Qt.createQmlObject("import QtQuick; Translate {}", hijo);
                        // `corrida` (opcional): lo que la fila se mueve por su cuenta (animacion de entrada).
                        // `desdeArriba` (opcional): la fila se dibuja desde su orilla de arriba (un Tramo), no desde
                        // su centro; asi queda en la diagonal con cualquier alto y no brinca al plegarse.
                        t.x = Qt.binding(() => (hijo.corrida ?? 0) + seccion.recorrido(vista.y + cuerpo.y + hijo.y - vista.contentY + (hijo.desdeArriba ? 0 : hijo.height / 2)));
                        hijo.transform = [t];
                        hechos.push(hijo);
                    }
                }
                onChildrenChanged: acomodar()
                Component.onCompleted: acomodar()
            }
        }

        // Barra de desplazamiento: riel y pulgar inclinados con la misma diagonal que la
        // columna, para que el pulgar corra sobre el riel sin moverse de lado.
        Item {
            id: barra
            visible: caja.desborda
            anchors.fill: parent
            // La barra va a `margen` del borde derecho y el contenido a `margen` de la barra.
            readonly property real grosor: 5
            readonly property real reserva: grosor + caja.margen
            readonly property real base: caja.width - caja.margen - grosor / 2

            BarraScroll {
                anchors.fill: parent
                grosor: barra.grosor
                desde: caja.margen
                largo: caja.height - 2 * caja.margen
                base: barra.base
                recorrido: y => seccion.recorrido(y)
                parte: vista.height / Math.max(1, vista.contentHeight)
                avance: rec.valor / Math.max(1, rec.maximo)
                activa: vista.desplazando
            }
        }
    }
}
