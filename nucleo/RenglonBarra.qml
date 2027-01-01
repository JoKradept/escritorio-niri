import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Barra de los ajustes de osu! (FormSliderBar): nombre y valor a la izquierda, y en la mitad derecha
// la barra con su agarradera. El puntito marca el valor de fabrica; doble clic regresa a el.
// Con `icono` lleva un cuadro que se pulsa (silenciar): `apagado` lo pone en rojo.
Item {
    id: barra
    readonly property Colores tinta: Tema.coloresDe(barra)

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
    Rectangle {
        id: cuadro
        visible: barra.icono !== ""
        x: 2; y: 2
        width: visible ? 38 : 0
        height: parent.height - 4
        topLeftRadius: 4
        bottomLeftRadius: 4
        color: barra.apagado ? Tema.rojo : tocar.containsMouse ? barra.tinta.superficie : barra.tinta.fondo
        Behavior on color { Cambio {} }
        Icono { anchors.centerIn: parent; text: barra.icono; tono: barra.apagado ? barra.tinta.fondoAlto : barra.tinta.contenido }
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
        Letra { width: parent.width; text: barra.texto; osu: 13; peso: Font.Medium; tono: barra.tinta.contenido; elide: Text.ElideRight }
        Letra { text: barra.apagado ? "Silencio" : Math.round(barra.valor * 100) + " %"; osu: 16; peso: Font.DemiBold }
    }
    Riel {
        id: riel
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * 0.5 - 8
        height: 40
        valor: barra.valor
        predeterminado: barra.predeterminado
        apagado: barra.apagado
        enfocado: barra.activeFocus
        onMovido: v => barra.poner(v)
        onRepuesto: barra.movido(barra.predeterminado)
    }
    Enfoque {}
    Connections { target: barra; function onMovido(v) { Sonidos.mueve(v); } }
}
