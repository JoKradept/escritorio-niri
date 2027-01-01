import QtQuick
import qs.nucleo

// Efecto de apretar de osu! (ShearedButton): mientras se presiona `objetivo` se encoge despacio,
// y al soltar regresa con rebote.
//   Apriete { objetivo: boton; presionado: area.pressed }
// `brincar()`: un brinquito (p. ej. al quedar elegido).
QtObject {
    id: apriete

    property Item objetivo
    property bool presionado: false
    property real minimo: 0.9
    property int baja: 2000               // ms; los botones rectos (OsuButton), 4000
    property real valor: 1

    function ir(a, ms, curva) { anima.stop(); anima.to = a; anima.duration = Movimiento.ms(ms); anima.easing.type = curva; anima.start(); }
    function brincar() { valor = 1 + (1 - minimo) * 0.6; ir(1, 1000, Easing.OutElastic); }
    onPresionadoChanged: presionado ? ir(minimo, baja, Easing.OutQuint) : ir(1, 1000, Easing.OutElastic)
    onValorChanged: if (objetivo) objetivo.scale = valor
    readonly property NumberAnimation anima: NumberAnimation { target: apriete; property: "valor" }
}
