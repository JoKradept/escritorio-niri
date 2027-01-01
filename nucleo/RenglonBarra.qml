import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Barra de los ajustes de osu! (FormSliderBar): nombre y valor a la izquierda, y en la mitad derecha
// la barra con su agarradera. El puntito marca el valor de fabrica; doble clic regresa a el.
// Con `icono` lleva un cuadro que se pulsa (silenciar): `apagado` lo pone en rojo.
Item {
    id: barra

    property string texto: ""
    property string icono: ""
    property bool apagado: false
    property string ayuda: ""
    property real valor: 0                  // 0 a 1
    property real predeterminado: NaN
    property real paso: 0.05
    signal movido(real valor)
    signal alternado

    readonly property real inclinacion: 0
    readonly property real radio: 5
    Layout.fillWidth: true
    implicitHeight: 50
    opacity: llegada.opacidad
    transform: Translate { x: llegada.corrida }

    readonly property bool esOpcion: true
    Llegada { id: llegada }
    Component.onCompleted: {
        for (let p = parent; p; p = p.parent)
            if (p.recien !== undefined) { if (p.recien) llegada.entrar(llegada.lugarDe(barra, "esOpcion")); break; }
    }

    function poner(v) { movido(Math.max(0, Math.min(1, Math.round(v / 0.01) * 0.01))); }
    activeFocusOnTab: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left || e.key === Qt.Key_H) poner(valor - paso);
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) poner(valor + paso);
        else { Tema.tecla(e, barra, () => barra.alternado()); return; }
        e.accepted = true;
    }

    HoverHandler { id: sobre }
    FondoRenglon { anchors.fill: parent; encima: sobre.hovered; enfocado: barra.activeFocus }
    WheelHandler {
        // Solo sobre la barra: en lo demas la rueda desplaza el panel.
        target: null
        enabled: riel.encima
        onWheel: e => barra.poner(barra.valor + (e.angleDelta.y > 0 ? barra.paso : -barra.paso))
    }

    Rectangle {
        id: cuadro
        visible: barra.icono !== ""
        x: 2; y: 2
        width: visible ? 38 : 0
        height: parent.height - 4
        topLeftRadius: 4
        bottomLeftRadius: 4
        color: barra.apagado ? Tema.rojo : tocar.containsMouse ? Tema.panel.superficie : Tema.panel.fondo
        Behavior on color { Tinte {} }
        Icono { anchors.centerIn: parent; text: barra.icono; tono: barra.apagado ? Tema.panel.fondoAlto : Tema.panel.contenido }
        Suena { target: tocar; prendido: !barra.apagado }
        MouseArea { id: tocar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.alternado() }
        Globo { visible: tocar.containsMouse && barra.ayuda !== ""; texto: barra.ayuda }
    }
    Column {
        anchors.left: cuadro.right
        anchors.leftMargin: 9
        anchors.right: riel.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Letra { width: parent.width; text: barra.texto; osu: 13; peso: Font.Medium; tono: Tema.panel.contenido; elide: Text.ElideRight }
        Letra { text: barra.apagado ? "Silencio" : Math.round(barra.valor * 100) + " %"; osu: 16; peso: Font.DemiBold }
    }
    Item {
        id: riel
        readonly property bool encima: mano.containsMouse || mano.pressed
        readonly property real recorrido: width - 10
        readonly property real x0: recorrido * Math.max(0, Math.min(1, sigue.valor))
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * 0.5 - 8
        height: 40
        Resorte { id: sigue; meta: Math.max(0, Math.min(1, barra.valor)); tipo: "seco"; respuesta: mano.pressed ? 0.12 : 0.24 }
        Rectangle { anchors.fill: parent; radius: 5; color: Tema.panel.fondo }
        Rectangle {
            width: riel.x0 + 5
            height: parent.height
            topLeftRadius: 5
            bottomLeftRadius: 5
            color: barra.apagado ? Qt.darker(Tema.panel.orilla, 1.6) : Tema.panel.orilla
            Behavior on color { Tinte {} }
        }
        Rectangle {
            x: riel.x0
            width: 10
            height: parent.height
            radius: 5
            color: riel.encima || barra.activeFocus ? Tema.panel.acento : Qt.darker(Tema.panel.acento, 1.1)
            Behavior on color { Tinte {} }
        }
        Rectangle {
            visible: !isNaN(barra.predeterminado)
            readonly property bool ahi: Math.abs(barra.valor - barra.predeterminado) < 0.005
            x: riel.recorrido * (isNaN(barra.predeterminado) ? 0 : barra.predeterminado) + 3
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: ahi ? 28 : 6
            radius: 2
            color: Tema.alfa(Tema.panel.contenido, ahi ? 0.7 : 0.35)
            Behavior on height { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutBack } }
        }
        MouseArea {
            id: mano
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            property bool repuesto: false       // tras el doble clic, un temblor no debe moverla
            function a(x) { return (x - 5) / riel.recorrido; }
            onPressed: m => { repuesto = false; barra.poner(a(m.x)); }
            onPositionChanged: m => { if (pressed && !repuesto) barra.poner(a(m.x)); }
            onDoubleClicked: if (!isNaN(barra.predeterminado)) { repuesto = true; barra.movido(barra.predeterminado); }
        }
    }
    Enfoque {}
    Connections { target: barra; function onMovido(v) { Sonidos.mueve(v); } }
}
