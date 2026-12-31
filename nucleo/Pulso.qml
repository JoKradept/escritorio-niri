pragma Singleton

import QtQuick
import Quickshell

// Pulso comun de lo que se mueve despacio y sin parar (triangulos, destellos): 30 por segundo para todos,
// en vez de un cuadro por refresco de la pantalla (120 o 165). Se detiene si nadie lo usa. Ver Ritmo.
Singleton {
    id: pulso
    property int usan: 0
    property double t: 0            // ms que lleva andando
    property int paso: 0            // cuantos van: lo lento avanza en los pares (Ritmo.cada)
    property double ultimo: 0
    Timer {
        interval: 33
        repeat: true
        running: pulso.usan > 0
        onRunningChanged: pulso.ultimo = Date.now()
        onTriggered: {
            const ahora = Date.now();
            pulso.paso++;
            pulso.t += Math.max(0, Math.min(100, ahora - pulso.ultimo));
            pulso.ultimo = ahora;
        }
    }
}
