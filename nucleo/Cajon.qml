import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Contenido de una ventanita de la barra, como los paneles que abre la barra de osu!: gris liso, con
// Rubros uno bajo otro; si no caben, se desplaza. Lo muestra Tablero. `forma`:
//   "panel":   cuelga de la barra, bajo su boton (el de la cuenta, LoginOverlay: 360 de ancho)
//   "lateral": pegado a la orilla derecha y de alto completo (NotificationOverlay: 320)
//   "suelta":  una tarjeta con margen y sin fondo propio (NowPlayingOverlay: 400)
// Medidas de osu!, a tamano 1 (la barra si se agranda; esto no: se veia borroso).
Item {
    id: cajon

    property string forma: "panel"
    property real ancho: forma === "lateral" ? 320 : forma === "suelta" ? 400 : 360
    property real altoMaximo: 100000        // lo que cabe en la pantalla (lo pone Tablero)
    default property alias contenido: cuerpo.data

    // Recien abierto: los Renglones entran en cascada. Despues ya no, aunque cambie la lista.
    property bool recien: true
    Timer { interval: 400; running: true; onTriggered: cajon.recien = false }

    readonly property real relleno: forma === "suelta" ? 0 : 8
    readonly property real altoNatural: cuerpo.implicitHeight + 2 * relleno
    implicitWidth: ancho
    implicitHeight: forma === "lateral" ? altoMaximo : Math.min(altoNatural, altoMaximo)
    width: ancho
    height: implicitHeight

    Flickable {
        id: vista
        anchors.fill: parent
        contentWidth: width
        contentHeight: cajon.altoNatural
        contentY: rec.valor
        interactive: false
        clip: cajon.forma !== "suelta"
        readonly property bool desborda: contentHeight > height + 1

        // El teclado llego a algo que no se ve: se desplaza hasta ahi (lo llama Enfoque).
        function mostrar(it) {
            const y = it.mapToItem(cuerpo, 0, 0).y + cuerpo.y;
            if (y < rec.meta + 10) rec.meta = rec.sujetar(y - 30);
            else if (y + it.height > rec.meta + height - 10) rec.meta = rec.sujetar(y + it.height - height + 20);
        }
        Recorrido {
            id: rec
            maximo: Math.max(0, vista.contentHeight - vista.height)
            onMaximoChanged: if (meta > maximo) meta = maximo
        }
        WheelHandler {
            enabled: vista.desborda
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => { rec.rueda(e); vista.moviendo = true; calma.restart(); }
        }
        property bool moviendo: false
        Timer { id: calma; interval: 600; onTriggered: vista.moviendo = false }

        ColumnLayout {
            id: cuerpo
            y: cajon.relleno
            width: cajon.width
            spacing: 0
        }
    }
    BarraScroll {
        visible: vista.desborda
        anchors.fill: parent
        conRiel: false
        inclinacion: 0
        grosor: 5
        desde: 6
        largo: cajon.height - 12
        base: cajon.width - 7
        parte: vista.height / Math.max(1, vista.contentHeight)
        avance: rec.valor / Math.max(1, rec.maximo)
        activa: vista.moviendo
    }
}
