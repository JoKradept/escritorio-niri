import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Contenido de una ventanita de la barra, como los paneles que abre la barra de osu!: gris liso,
// con Rubros uno bajo otro; si no caben, se desplaza (`cabeza` se queda fija). Lo muestra Tablero. `forma`:
//   "panel":   cuelga de la barra, bajo su boton (el de la cuenta, LoginOverlay: 360 de ancho)
//   "lateral": pegado a la orilla derecha y de alto completo (NotificationOverlay; mas ancha: 380)
//   "suelta":  una tarjeta con margen y sin fondo propio (NowPlayingOverlay: 400)
// Medidas de osu!, a tamano 1 (la barra si se agranda; esto no: se veia borroso).
Item {
    id: cajon

    property string forma: "panel"
    readonly property Colores colores: Tema.barra      // ver Tema.coloresDe
    property real ancho: forma === "lateral" ? 380 : forma === "suelta" ? 400 : 360
    property real altoMaximo: 100000        // lo que cabe en la pantalla (lo pone Tablero)
    property string seccion: ""            // la de Super+O con el detalle: agrega el renglon que la abre
    default property alias contenido: cuerpo.data
    property alias cabeza: fijoArriba.data

    // Recien abierto: los Renglones entran en cascada. Despues ya no, aunque cambie la lista.
    property bool recien: true
    Timer { interval: 400; running: true; onTriggered: cajon.recien = false }

    // Mientras se arma: lo que ya estaba no se despliega (ver Aparece).
    property bool naciendo: true
    Timer { interval: 60; running: true; onTriggered: cajon.naciendo = false }

    readonly property real relleno: forma === "suelta" ? 0 : forma === "lateral" ? 16 : 20
    readonly property real altoNatural: cuerpo.implicitHeight + 2 * cuerpo.y + (masAjustes.active ? masAjustes.height + 8 : 0)
    implicitWidth: ancho
    implicitHeight: forma === "lateral" ? altoMaximo : Math.min(altoNatural, altoMaximo)
    width: ancho
    height: implicitHeight

    Flickable {
        id: vista
        y: fijoArriba.height
        width: parent.width
        height: parent.height - fijoArriba.height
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
            x: cajon.relleno
            y: Math.min(14, cajon.relleno)
            width: cajon.width - 2 * x
            spacing: cajon.forma === "panel" ? 8 : 0
        }
        Loader {
            id: masAjustes
            active: cajon.seccion !== ""
            x: cuerpo.x
            y: cuerpo.y + cuerpo.implicitHeight + 8
            width: cuerpo.width
            sourceComponent: MasAjustes { seccion: cajon.seccion }
        }
    }
    Item { id: fijoArriba; width: parent.width; height: childrenRect.height }
    BarraScroll {
        visible: vista.desborda
        anchors.fill: vista
        conRiel: false
        inclinacion: 0
        grosor: 5
        desde: 6
        largo: vista.height - 12
        base: cajon.width - 7
        parte: vista.height / Math.max(1, vista.contentHeight)
        avance: rec.valor / Math.max(1, rec.maximo)
        activa: vista.moviendo
    }
}
