import QtQuick
import qs.nucleo

// La barra de los ajustes de osu! (FormSliderBar), sola: se arrastra o se mueve con la rueda. El puntito marca el
// valor de fabrica (doble clic regresa a el). `solo`: recibe el teclado (en un RenglonBarra lo recibe el renglon).
Item {
    id: riel
    readonly property Colores tinta: Tema.coloresDe(riel)

    property real valor: 0                  // 0 a 1
    property real predeterminado: NaN
    property real paso: 0.05
    property bool apagado: false
    property bool enfocado: activeFocus
    property bool solo: false
    property color lleno: riel.tinta.orilla
    property color hueco: riel.tinta.fondo
    property color mango: riel.tinta.acento
    signal movido(real valor)
    signal repuesto

    readonly property real inclinacion: 0
    readonly property real radio: 5
    readonly property bool encima: mano.containsMouse || mano.pressed
    readonly property real recorrido: width - 10
    readonly property real x0: recorrido * Math.max(0, Math.min(1, sigue.valor))
    function mover(v) { movido(Math.max(0, Math.min(1, Math.round(v / 0.01) * 0.01))); }

    Resorte { id: sigue; meta: Math.max(0, Math.min(1, riel.valor)); rebote: 1.2; dura: 250 }
    Rectangle { anchors.fill: parent; radius: 5; color: riel.hueco }
    Rectangle {
        width: riel.x0 + 5
        height: parent.height
        topLeftRadius: 5
        bottomLeftRadius: 5
        color: riel.apagado ? Qt.darker(riel.lleno, 1.6) : riel.lleno
        Behavior on color { Cambio {} }
    }
    Rectangle {
        x: riel.x0
        width: 10
        height: parent.height
        radius: 5
        color: riel.encima || riel.enfocado ? riel.mango : Qt.darker(riel.mango, 1.1)
        Behavior on color { Cambio {} }
    }
    Rectangle {
        visible: !isNaN(riel.predeterminado)
        readonly property bool ahi: Math.abs(riel.valor - riel.predeterminado) < 0.005
        x: riel.recorrido * (isNaN(riel.predeterminado) ? 0 : riel.predeterminado) + 3
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: ahi ? 28 : 6
        radius: 2
        color: Tema.alfa(riel.tinta.contenido, ahi ? 0.7 : 0.35)
        Behavior on height { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutElastic; easing.period: 1.2 } }
    }
    MouseArea {
        id: mano
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property bool repuesto: false       // tras el doble clic, un temblor no debe moverla
        function a(x) { return (x - 5) / riel.recorrido; }
        onPressed: m => { repuesto = false; riel.mover(a(m.x)); }
        onPositionChanged: m => { if (pressed && !repuesto) riel.mover(a(m.x)); }
        onDoubleClicked: if (!isNaN(riel.predeterminado)) { repuesto = true; riel.repuesto(); }
    }
    WheelHandler {
        target: null
        onWheel: e => riel.mover(riel.valor + (e.angleDelta.y > 0 ? riel.paso : -riel.paso))
    }
    activeFocusOnTab: solo
    Keys.onPressed: e => {
        if (riel.solo) Tema.tecla(e, riel, null, d => riel.mover(riel.valor + d * riel.paso));
    }
    Enfoque { visible: riel.solo }
    Connections { target: riel; enabled: riel.solo; function onMovido(v) { Sonidos.mueve(v); } }
}
