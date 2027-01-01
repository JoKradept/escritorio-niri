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
    property real grosor: 5

    // Se llena desde 0 al aparecer. `enVivo` (nivel de sonido): sube de golpe y baja rapido.
    property bool enVivo: false
    readonly property real vista: Math.max(0, enVivo ? nivel : llena.valor)
    Resorte { id: llena; inicio: 0; meta: medidor.enVivo ? 0 : Math.max(0, Math.min(1, medidor.fraccion)); tipo: "largo" }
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

    spacing: 4

    RowLayout {
        visible: medidor.izquierda !== "" || medidor.derecha !== ""
        Layout.fillWidth: true
        Texto { text: medidor.izquierda; tipo: "control"; tono: Tema.texto }
        Item { Layout.fillWidth: true }
        Texto { text: medidor.derecha; tipo: "control"; tono: Tema.texto }
    }
    Item {
        Layout.fillWidth: true
        implicitHeight: medidor.grosor
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Tema.alfa(Tema.fondoAlto, 0.9)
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
