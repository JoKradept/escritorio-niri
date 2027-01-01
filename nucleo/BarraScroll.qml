import QtQuick
import qs.nucleo

// Barra de desplazamiento inclinada: el pulgar corre por la misma diagonal que lo que mueve.
// La usan Seccion y Selector. `recorrido(y)`: cuanto se corre de lado a esa altura.
Item {
    id: barra

    property real grosor: 5
    property real desde: 0                  // y donde empieza el riel
    property real largo: height
    property real base: width - grosor / 2
    property real avance: 0                 // 0..1
    property real parte: 1                  // cuanto de la lista se ve (0..1)
    property real minimoPulgar: 30
    property bool conRiel: true
    property bool activa: false
    property var recorrido: y => 0
    property real inclinacion: Tema.inclinacion     // 0: recta (Lateral)

    Forma {
        visible: barra.conRiel
        width: barra.grosor
        inclinacion: barra.inclinacion
        radius: width / 2
        y: barra.desde
        height: barra.largo
        x: barra.base + barra.recorrido(y + height / 2) - width / 2
        color: Tema.alfa(Tema.texto, 0.10)
    }
    Forma {
        width: barra.grosor
        inclinacion: barra.inclinacion
        radius: width / 2
        height: Math.max(barra.minimoPulgar, barra.largo * Math.min(1, barra.parte))
        y: barra.desde + (barra.largo - height) * Math.max(0, Math.min(1, barra.avance))
        x: barra.base + barra.recorrido(y + height / 2) - width / 2
        color: Tema.alfa(Tema.texto, barra.activa ? 0.8 : 0.5)
        Behavior on color { ColorAnimation { duration: Movimiento.ms(100) } }
    }
}
