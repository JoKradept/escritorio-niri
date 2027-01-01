import QtQuick
import qs.nucleo

// Destello blanco de los botones de osu! al pulsarlos. Cubre a su padre:  Destello { id: d }   ... d.dar()
Forma {
    id: destello
    function dar() { apaga.restart(); }
    anchors.fill: parent
    color: "#ffffff"
    opacity: 0
    visible: opacity > 0
    NumberAnimation on opacity { id: apaga; running: false; from: 0.9; to: 0; duration: Movimiento.ms(800); easing.type: Easing.OutQuint }
}
