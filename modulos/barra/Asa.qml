import QtQuick

// Encima de un renglon de la canasta: arrastrarlo lleva `cosas` a otra app. El clic pasa de largo.
Item {
    id: asa

    property var canasta
    property var cosas: []
    anchors.fill: parent

    Drag.dragType: Drag.Automatic
    Drag.active: mano.active
    Drag.supportedActions: Qt.CopyAction
    Drag.proposedAction: Qt.CopyAction
    Drag.mimeData: canasta.datos(cosas)
    Drag.hotSpot: Qt.point(20, 20)
    Drag.onDragStarted: canasta.arrastra = true
    // Despues: al apagarse se destruye esta ventanita, y Qt aun la esta usando.
    Drag.onDragFinished: Qt.callLater(c => { c.arrastra = false; }, canasta)

    // El dibujo que sigue al raton se toma al presionar: al empezar a mover ya esta listo.
    PointHandler { onActiveChanged: if (active) asa.parent.grabToImage(r => { asa.Drag.imageSource = r.url; }) }
    DragHandler { id: mano; target: null; enabled: asa.cosas.length > 0; cursorShape: Qt.OpenHandCursor }
}
