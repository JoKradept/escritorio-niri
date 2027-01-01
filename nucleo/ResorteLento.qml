import QtQuick
import qs.nucleo

// Un Resorte a 30 pasos por segundo en vez de uno por refresco (120 o 165). Para detalles chicos que se
// mueven seguido aunque nadie toque nada, como el tic del reloj.
Resorte {
    id: lento
    fisico: true
    readonly property Timer paso: Timer {
        interval: 33
        repeat: true
        onTriggered: lento.avanzar(0.033)
    }
    function saltar(v) { paso.stop(); poner(v); }
    function arrancar() { afinar(); paso.start(); }
}
