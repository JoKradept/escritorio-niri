pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.nucleo

// Pulso comun de lo que se mueve despacio y sin parar (triangulos, destellos): 30 por segundo para todos,
// en vez de un cuadro por refresco de la pantalla (120 o 165). Se detiene si nadie lo usa. Ver Ritmo.
Singleton {
    id: pulso
    property int usan: 0
    property double t: 0            // ms que lleva andando
    property int paso: 0            // cuantos van: lo lento avanza en los pares (Ritmo.cada)
    property double ultimo: 0
    property int informan: 0        // de esos, los que no son adorno: con ellos no se frena
    readonly property bool ahorra: informan === 0 && UPower.onBattery && (UPower.displayDevice?.isLaptopBattery ?? false) && Preferencias.leer("aspecto.adornosBateria", true)
    readonly property int cada: ahorra ? 66 : 33       // ms entre pasos
    Timer {
        interval: pulso.cada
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
