import QtQuick
import Quickshell
import qs.nucleo

// Globo de ayuda (OsuTooltip): cajita oscura con texto. Sale a los 220 ms y se va a los 150.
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

    width: (rodar ? contador.implicitWidth : Math.min(490, etiqueta.implicitWidth)) + 10
    height: etiqueta.implicitHeight + 8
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
        visible: contenido.opacity > 0

        Item {
            id: contenido
            anchors.fill: parent
            opacity: 0
            Rectangle {
                id: fondo
                anchors.fill: parent
                radius: 5
                color: "#222222"
                opacity: 0.9
                ColorAnimation on color { id: cambio; running: false; from: "#333333"; to: "#222222"; duration: 1000; easing.type: Easing.OutQuint }
            }
            Contador {
                id: contador
                visible: globo.rodar
                anchors.centerIn: parent
                texto: globo.rodar ? globo.texto : ""
            }
            Letra {
                id: etiqueta
                visible: !globo.rodar
                anchors.centerIn: parent
                width: globo.width - 10
                text: globo.texto
                osu: 14
                peso: Font.Medium
                wrapMode: Text.Wrap
            }
        }
    }
    onMostrarChanged: if (mostrar) { salida.stop(); entrada.restart(); } else { entrada.stop(); salida.restart(); }
    onTextoChanged: if (capa.visible && !rodar) cambio.restart()
    SequentialAnimation {
        id: entrada
        PauseAnimation { duration: contenido.opacity > 0 ? 0 : 220 }
        // Lo que explica pudo moverse desde la ultima vez (la fila se reacomodo): se vuelve a medir.
        ScriptAction { script: capa.anchor.updateAnchor() }
        NumberAnimation { target: contenido; property: "opacity"; to: 1; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
    }
    SequentialAnimation {
        id: salida
        PauseAnimation { duration: contenido.opacity > 0 ? 150 : 0 }
        NumberAnimation { target: contenido; property: "opacity"; to: 0; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
    }
}
