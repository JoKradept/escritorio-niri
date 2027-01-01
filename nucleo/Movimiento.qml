pragma Singleton

import QtQuick
import qs.nucleo

// Caracter de todo el movimiento de la UI, en un solo lugar. Lo usan Resorte y lo que se
// arma con el (Apriete, Llegada, Orillas, Recorrido...).
//   respuesta: segundos que tarda en ir y volver una vez (mas chico = mas rapido)
//   freno: 1 = llega sin pasarse; menos = se pasa un poco y regresa (0.5 = rebote marcado)
QtObject {
    readonly property var tipos: ({
        vivo:   { respuesta: 0.26, freno: 0.52 },   // detalles: iconos, rayitas, lo que se asoma
        agil:   { respuesta: 0.24, freno: 0.75 },   // piezas que cambian de lugar o de tamano
        suave:  { respuesta: 0.34, freno: 0.86 },   // bloques grandes: listas, tarjetas, plegados
        seco:   { respuesta: 0.22, freno: 1.0 },    // valores exactos: barras y porcentajes
        amplio: { respuesta: 0.42, freno: 0.80 },   // entradas
        largo:  { respuesta: 0.75, freno: 1.0 }     // estelas y medidores que se llenan
    })
    // De los ajustes: que tan rapido va todo, o sin animaciones.
    readonly property bool elegida: Preferencias.leer("aspecto.animaciones", true)      // lo de los ajustes
    readonly property bool anima: elegida && !Juego.quieto      // en modo juego no, sin cambiar el ajuste
    readonly property real velocidad: Math.max(0.25, Math.min(4, Number(Preferencias.leer("aspecto.velocidad", 1)) || 1))      // con 0 nada llegaria a verse
    // Para las animaciones con duracion fija:  NumberAnimation { duration: Movimiento.ms(300) }
    function ms(n) { return anima ? n / velocidad : 0; }
    // Tiempos de color y transparencia: rapidos al principio, sin corte al final.
    readonly property int color: ms(200)
    readonly property int fundido: ms(170)
}
