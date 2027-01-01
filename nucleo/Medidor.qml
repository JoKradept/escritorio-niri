import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Barra delgada de solo lectura con texto en los extremos, como "Tasa de exito" o
// "Valoracion de los usuarios" en osu!.
ColumnLayout {
    id: medidor

    property real fraccion: 0           // 0..1
    property color tono: Tema.lima
    property string izquierda: ""       // texto arriba a la izquierda
    property string derecha: ""         // texto arriba a la derecha
    property real grosor: 4

    // Se llena desde 0 al aparecer. `enVivo` (nivel de sonido): sube de golpe y baja rapido.
    property bool enVivo: false
    readonly property real vista: Math.max(0, enVivo ? nivel : llena)
    property real llena: 0
    Component.onCompleted: llena = Qt.binding(() => enVivo ? 0 : Math.max(0, Math.min(1, fraccion)))
    Behavior on llena { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
    // En vivo el nivel cambia sin parar: con Ritmo, 30 por segundo.
    property real nivel: 0
    Ritmo {
        adorno: false
        activo: medidor.enVivo && medidor.visible && (medidor.Window.window?.visible ?? false)
        onTChanged: {
            const d = Math.max(0, Math.min(1, medidor.fraccion)) - medidor.nivel;
            if (Math.abs(d) > 0.002) medidor.nivel += d * (d > 0 ? 0.8 : 0.45);
        }
    }

    spacing: 2

    RowLayout {
        visible: medidor.izquierda !== "" || medidor.derecha !== ""
        Layout.fillWidth: true
        Texto { text: medidor.izquierda; font.pixelSize: Tema.letraOsu(14); tono: Tema.contenido }
        Item { Layout.fillWidth: true }
        Texto { text: medidor.derecha; font.pixelSize: Tema.letraOsu(14); tono: Tema.contenido }
    }
    Item {
        Layout.fillWidth: true
        implicitHeight: medidor.grosor
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Tema.fondoAlto
        }
        Rectangle {
            height: parent.height
            radius: height / 2
            width: Math.max(height, parent.width * medidor.vista)
            visible: medidor.fraccion > 0 || medidor.vista > 0.005
            color: medidor.tono
        }
    }
}
