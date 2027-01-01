import QtQuick

// Encima de un renglon o una tarjeta: se puede arrastrar. El clic pasa de largo.
//   Asa { dueno: canasta; datos: () => ({ "text/plain": "hola" }) }
// `datos` se pide al presionar. Mientras dura, `dueno.arrastra` es true: quien lo trae no debe destruirse.
Item {
    id: asa

    property var dueno
    property var datos
    property real foto: 1                   // tamano del dibujo que sigue al raton
    anchors.fill: parent

    Drag.dragType: Drag.Automatic
    Drag.active: mano.active
    Drag.supportedActions: Qt.CopyAction
    Drag.proposedAction: Qt.CopyAction
    Drag.hotSpot: Qt.point(20, 20)
    Drag.onDragStarted: dueno.arrastra = true
    // Despues: al apagarse se destruye esta ventanita, y Qt aun la esta usando.
    Drag.onDragFinished: Qt.callLater(c => { c.arrastra = false; }, dueno)

    // El dibujo que sigue al raton se toma al presionar: al empezar a mover ya esta listo.
    PointHandler { onActiveChanged: if (active) {
        asa.Drag.mimeData = asa.datos();
        asa.parent.grabToImage(r => { asa.Drag.imageSource = r.url; }, Qt.size(asa.width * asa.foto, asa.height * asa.foto));
    } }
    DragHandler { id: mano; target: null; cursorShape: Qt.OpenHandCursor }
}
