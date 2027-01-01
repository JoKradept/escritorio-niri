import QtQuick
import Quickshell
import qs.nucleo

// La ventanita de Globo.
PopupWindow {
    id: capa
    required property Item de         // el Globo
    readonly property real ancho: de.rodar ? contador.implicitWidth : Math.min(490, etiqueta.implicitWidth)
    readonly property real alto: etiqueta.implicitHeight
    readonly property real deMas: 1 - 1 / (parseFloat(Quickshell.env("QT_SCALE_FACTOR")) || 1)
    // Con QT_SCALE_FACTOR, Qt agranda el ancla respecto a la esquina del escritorio y no a la de la
    // ventana: en un monitor que no empieza en 0 el globo se iba a la orilla izquierda. Se compensa.
    anchor.window: de.QsWindow.window
    anchor.onAnchoring: {
        const p = de.mapToItem(null, de.width / 2, 0);
        const m = de.QsWindow.window?.screen;
        anchor.rect.x = p.x + (m?.x ?? 0) * capa.deMas;
        anchor.rect.y = p.y + (m?.y ?? 0) * capa.deMas;
    }
    anchor.rect.width: 1
    anchor.rect.height: 1
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Bottom
    anchor.adjustment: PopupAdjustment.Slide | PopupAdjustment.Flip
    implicitWidth: Math.max(1, de.width)
    implicitHeight: Math.max(1, de.height)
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
            visible: de.rodar
            anchors.centerIn: parent
            texto: de.rodar ? de.texto : ""
        }
        Letra {
            id: etiqueta
            visible: !de.rodar
            anchors.centerIn: parent
            width: de.width - 10
            text: de.texto
            osu: 14
            peso: Font.Medium
            wrapMode: Text.Wrap
        }
    }

    readonly property bool mostrar: de.mostrar
    onMostrarChanged: if (mostrar) { salida.stop(); entrada.restart(); } else { entrada.stop(); salida.restart(); }
    readonly property string texto: de.texto
    onTextoChanged: if (visible && !de.rodar) cambio.restart()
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
