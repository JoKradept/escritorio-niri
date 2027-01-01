import QtQuick
import qs.nucleo

// El interruptor de osu! (SwitchButton): apagado, angosto y solo la orilla; prendido, lleno.
Item {
    id: interruptor
    readonly property Colores tinta: Tema.coloresDe(interruptor)

    property bool activo: false
    property bool habilitado: true
    property bool encima: area.containsMouse
    signal cambiado(bool valor)
    readonly property real inclinacion: 0   // para Enfoque
    readonly property real radio: 8

    implicitWidth: 56
    implicitHeight: 16

    readonly property color base: encima ? interruptor.tinta.acento : activo ? Tema.oscuro(interruptor.tinta.acento, 0.1) : interruptor.tinta.orilla
    readonly property color orilla: habilitado ? base : Tema.oscuro(base, 0.4)
    Rectangle {
        anchors.centerIn: parent
        width: parent.width * (interruptor.activo ? 1 : 0.75)
        Behavior on width {
            NumberAnimation {
                duration: Movimiento.ms(interruptor.activo ? 200 : 120)
                easing.type: interruptor.activo ? Easing.OutElastic : Easing.OutExpo
                easing.period: 1.2
            }
        }
        height: parent.height
        radius: height / 2
        color: Tema.alfa(interruptor.orilla, interruptor.activo ? 1 : 0)
        border.width: 3.2
        border.color: interruptor.orilla
        Behavior on color { Cambio {} }
        Behavior on border.color { Cambio {} }
    }
    Suena { target: area; prendido: interruptor.activo }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: interruptor.habilitado
        cursorShape: Qt.PointingHandCursor
        onClicked: interruptor.cambiado(!interruptor.activo)
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: interruptor.habilitado
    Keys.onPressed: e => Tema.tecla(e, interruptor, () => { if (interruptor.habilitado) interruptor.cambiado(!interruptor.activo); })
    Enfoque {}
}
