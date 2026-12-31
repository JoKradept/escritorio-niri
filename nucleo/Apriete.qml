import QtQuick
import qs.nucleo

// Efecto de apretar: encoge `objetivo` al presionar y rebota al soltar.
//   Apriete { objetivo: boton; presionado: area.pressed }
// `brincar()`: un brinquito (p. ej. al quedar elegido).
Resorte {
    id: apriete

    property Item objetivo
    property bool presionado: false
    // Por defecto se encoge los mismos pixeles, sea chico o ancho: un boton largo con un
    // porcentaje fijo se veria caer mucho mas que uno chico.
    property real minimo: objetivo && objetivo.width > 0 ? 1 - Math.min(0.1, 7 / objetivo.width) : 0.94

    meta: presionado ? minimo : 1
    respuesta: presionado ? 0.15 : 0.3
    freno: presionado ? 0.9 : 0.42
    function brincar() { empujar(1.7); }
    onValorChanged: if (objetivo) objetivo.scale = valor
}
