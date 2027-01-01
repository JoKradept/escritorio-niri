pragma Singleton

import QtQuick
import qs.nucleo

// Caracter de todo el movimiento de la UI, en un solo lugar: las duraciones (ms) que usa osu! con su curva OutQuint.
// Lo usan Resorte y lo que se arma con el (Llegada, Orillas, Presencia...).
QtObject {
    readonly property var tipos: ({
        vivo:   500,    // detalles: iconos, rayitas, lo que se asoma
        agil:   300,    // piezas que cambian de lugar o de tamano
        suave:  500,    // bloques grandes: listas, tarjetas, plegados
        seco:   400,    // valores exactos: barras y porcentajes
        amplio: 600,    // entradas
        largo:  1000    // estelas y medidores que se llenan
    })
    // De los ajustes: que tan rapido va todo, o sin animaciones.
    readonly property bool elegida: Preferencias.leer("aspecto.animaciones", true)      // lo de los ajustes
    readonly property bool anima: elegida && !Juego.quieto      // en modo juego no, sin cambiar el ajuste
    readonly property real velocidad: Math.max(0.25, Math.min(4, Number(Preferencias.leer("aspecto.velocidad", 1)) || 1))      // con 0 nada llegaria a verse
    // Para las animaciones con duracion fija:  NumberAnimation { duration: Movimiento.ms(300) }
    function ms(n) { return anima ? n / velocidad : 0; }
    // Tiempos de color y transparencia: rapidos al principio, sin corte al final.
    readonly property int color: ms(300)
    readonly property int fundido: ms(200)
}
