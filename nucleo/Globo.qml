import QtQuick
import Quickshell
import qs.nucleo

// Globo de ayuda estilo osu! ("1,1 estrellas"): paralelogramo oscuro con texto.
// Se pone dentro de lo que explica:  Globo { texto: "..."; visible: area.containsMouse }
// Se centra bajo su padre (o arriba con `arriba: true`); `x` se puede fijar a mano.
// Es una ventanita aparte (PopupWindow): nunca la corta la orilla de la ventana donde esta (una barra
// baja, una ventanita chica) ni la tapa nada. Si no cabe en la pantalla, niri la desliza o la voltea.
// No recibe el raton: el cursor pasa a lo de abajo y el globo no parpadea.
Item {
    id: globo

    property string texto: ""
    property bool arriba: false
    property bool rodar: false      // los digitos ruedan al cambiar (Contador)

    width: (rodar ? contador.implicitWidth : etiqueta.implicitWidth) + 22
    height: etiqueta.implicitHeight + 10
    x: parent ? (parent.width - width) / 2 : 0
    y: arriba ? -height - 6 : (parent ? parent.height + 6 : 0)

    readonly property real deMas: 1 - 1 / (parseFloat(Quickshell.env("QT_SCALE_FACTOR")) || 1)
    readonly property bool mostrar: globo.visible && globo.texto !== "" && globo.width > 0

    PopupWindow {
        id: capa
        // Con QT_SCALE_FACTOR, Qt agranda el ancla respecto a la esquina del escritorio y no a la de la
        // ventana: en un monitor que no empieza en 0 el globo se iba a la orilla izquierda. Se compensa.
        anchor.window: globo.QsWindow.window
        anchor.onAnchoring: {
            const p = globo.mapToItem(null, globo.width / 2, 0);
            const m = globo.QsWindow.window?.screen;
            anchor.rect.x = p.x + (m?.x ?? 0) * globo.deMas;
            anchor.rect.y = p.y + (m?.y ?? 0) * globo.deMas;
        }
        anchor.rect.width: 1
        anchor.rect.height: 1
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Bottom
        anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
        implicitWidth: Math.max(1, globo.width)
        implicitHeight: Math.max(1, globo.height)
        color: "transparent"
        mask: Region {}
        visible: globo.mostrar || salida.running

        // Brota de lo que explica y se va mas rapido de lo que llego.
        Item {
            id: contenido
            anchors.fill: parent
            transformOrigin: globo.arriba ? Item.Bottom : Item.Top
            opacity: 0
            Forma {
                anchors.fill: parent
                radius: Tema.radioForma
                color: Tema.alfa(Tema.fondoAlto, 0.96)
                border.width: 1
                border.color: Tema.superficie
            }
            Contador {
                id: contador
                visible: globo.rodar
                anchors.centerIn: parent
                texto: globo.rodar ? globo.texto : ""
            }
            Texto {
                id: etiqueta
                visible: !globo.rodar
                anchors.centerIn: parent
                text: globo.texto
                tipo: "control"
                tono: Tema.texto
            }
        }
    }
    onMostrarChanged: {
        // Lo que explica pudo moverse desde la ultima vez (la fila se reacomodo): se vuelve a medir.
        if (mostrar) { capa.anchor.updateAnchor(); salida.stop(); entrada.restart(); }
        else { entrada.stop(); salida.restart(); }
    }
    ParallelAnimation {
        id: entrada
        NumberAnimation { target: contenido; property: "opacity"; from: 0; to: 1; duration: Movimiento.ms(110); easing.type: Easing.OutCubic }
        NumberAnimation { target: contenido; property: "scale"; from: 0.8; to: 1; duration: Movimiento.ms(220); easing.type: Easing.OutBack; easing.overshoot: 2 }
    }
    NumberAnimation { id: salida; target: contenido; property: "opacity"; to: 0; duration: Movimiento.ms(90) }
}
