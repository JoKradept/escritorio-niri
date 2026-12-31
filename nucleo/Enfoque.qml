import QtQuick
import qs.nucleo

// Marco que rodea al control que tiene el foco del teclado (se llega con Tab / Shift+Tab,
// o con las flechas arriba/abajo). Va dentro del control, al final:
//   activeFocusOnTab: true
//   Keys.onPressed: e => Tema.tecla(e, boton, () => boton.pulsado())
//   Enfoque {}
// Si el control esta dentro de algo que se desplaza (Seccion, Tablero), le piden que lo muestre.
Forma {
    id: enfoque
    readonly property Item dueno: parent
    readonly property bool activo: dueno?.activeFocus ?? false

    anchors.fill: parent
    anchors.margins: -3
    z: 1000
    color: "transparent"
    inclinacion: dueno && dueno.inclinacion !== undefined ? dueno.inclinacion : Tema.inclinacion
    radius: (dueno && typeof dueno.radio === "number" ? dueno.radio : Tema.radioForma) + 3
    border.width: 2
    border.color: Tema.texto
    opacity: activo ? 1 : 0
    scale: activo ? 1 : 1.04
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(120) } }
    Behavior on scale { NumberAnimation { duration: Movimiento.ms(160); easing.type: Easing.OutCubic } }

    onActivoChanged: if (activo) {
        for (let p = dueno.parent; p; p = p.parent)
            if (typeof p.mostrar === "function") p.mostrar(dueno);
    }
}
