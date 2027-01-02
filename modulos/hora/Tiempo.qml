import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.nucleo
import "hora.js" as H

// Pestana «Tiempo»: el temporizador y las alarmas.
RowLayout {
    id: tiempo
    property var datos
    readonly property Colores tinta: Tema.coloresDe(tiempo)
    spacing: 60
    component Accion: AccionNota { inclinacion: 0; fuerte: true; tono: tiempo.tinta.acento; Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 40; letra: 14 }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        spacing: 12
        Letra { Layout.preferredHeight: 36; text: "Temporizador"; osu: 24; peso: Font.Bold }
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 240
            implicitHeight: 240
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                component Aro: ShapePath {
                    property real parte: 1
                    fillColor: "transparent"
                    strokeWidth: 14
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 120; centerY: 120; radiusX: 110; radiusY: 110; startAngle: -90; sweepAngle: 360 * parte }
                }
                Aro { strokeColor: tiempo.tinta.superficie2 }
                Aro {
                    strokeColor: tiempo.datos.resta > 0 ? tiempo.tinta.acento : "transparent"
                    parte: Math.min(1, tiempo.datos.resta / Math.max(1, tiempo.datos.total))
                    Behavior on parte { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
                }
            }
            Letra { anchors.centerIn: parent; readonly property int s: tiempo.datos.resta || tiempo.datos.total; text: H.resta(s); osu: s >= 3600 ? 44 : 56; peso: Font.Bold; tono: tiempo.datos.resta > 0 ? "#ffffff" : tiempo.tinta.textoTenue }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [1, 5, 10, 25, 60]
                Accion { required property int modelData; fuerte: false; texto: modelData === 60 ? "1 h" : modelData + " min"; onPulsado: tiempo.datos.empezar(modelData * 60) }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Accion { texto: tiempo.datos.corre ? "Pausar" : tiempo.datos.resta > 0 ? "Seguir" : "Empezar"; onPulsado: tiempo.datos.pausar() }
            Accion { fuerte: false; texto: "+1 min"; onPulsado: if (tiempo.datos.resta > 0) tiempo.datos.sumar(60); else tiempo.datos.empezar(60) }
            Accion { fuerte: false; visible: tiempo.datos.resta > 0; texto: "Quitar"; onPulsado: tiempo.datos.quitar() }
        }
    }

    ColumnLayout {
        id: lado
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        spacing: 8
        property int h: 7
        property int m: 0
        property var dias: []
        Letra { Layout.preferredHeight: 36; text: "Alarmas"; osu: 24; peso: Font.Bold }
        Repeater {
            model: tiempo.datos.alarmas
            Rectangle {
                id: fila
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 56
                radius: 6
                color: tiempo.tinta.fondoMedio
                Column {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    Letra { text: H.hora(fila.modelData.h, fila.modelData.m, tiempo.datos.doce); osu: 20; peso: Font.Bold; tono: fila.modelData.on ? "#ffffff" : tiempo.tinta.textoTenue }
                    Letra {
                        text: (fila.modelData.pospuesta ? "Pospuesta" : H.cuales(fila.modelData.dias)) + (fila.modelData.on ? " · " + H.falta(fila.modelData.toca - reloj.ahora) : "")
                        osu: 13; peso: Font.Medium; tono: tiempo.tinta.textoSuave
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Interruptor { visible: !fila.modelData.pospuesta; anchors.verticalCenter: parent.verticalCenter; activo: fila.modelData.on; onCambiado: v => tiempo.datos.prender(fila.modelData, v) }
                    BotonBarra { implicitWidth: 34; implicitHeight: 34; tam: "normal"; icono: "󰅖"; texto: "Quitar alarma"; onPulsado: tiempo.datos.borrar(fila.modelData) }
                }
            }
        }
        Timer { id: reloj; property double ahora: Date.now(); running: true; repeat: true; interval: 15000; onTriggered: ahora = Date.now() }
        Connections { target: tiempo.datos; function onAlarmasChanged() { reloj.ahora = Date.now(); } }
        Letra { visible: tiempo.datos.alarmas.length === 0; text: "No tienes alarmas."; osu: 16; peso: Font.Medium; tono: tiempo.tinta.textoSuave }

        // ---- una nueva: la rueda sobre la hora o los minutos tambien los mueve
        component Cifra: Rectangle {
            id: cifra
            property string texto
            signal mueve(int n)
            implicitWidth: 132
            implicitHeight: 52
            radius: 6
            color: tiempo.tinta.fondoMedio
            BotonBarra { implicitWidth: 34; implicitHeight: 52; tam: "normal"; icono: "󰍴"; onPulsado: cifra.mueve(-1) }
            Letra { anchors.centerIn: parent; text: cifra.texto; osu: 24; peso: Font.Bold }
            BotonBarra { anchors.right: parent.right; implicitWidth: 34; implicitHeight: 52; tam: "normal"; icono: "󰐕"; onPulsado: cifra.mueve(1) }
            WheelHandler {
                property real junta: 0
                onWheel: e => { junta += e.angleDelta.y; const n = Math.trunc(junta / 120); junta -= n * 120; if (n !== 0) cifra.mueve(n); }
            }
        }
        RowLayout {
            Layout.topMargin: 12
            spacing: 8
            Cifra { texto: tiempo.datos.doce ? "" + (lado.h % 12 || 12) : H.dos(lado.h); onMueve: n => lado.h = (lado.h + n + 24) % 24 }
            Letra { text: ":"; osu: 24; peso: Font.Bold }
            Cifra { texto: H.dos(lado.m); onMueve: n => lado.m = ((Math.round(lado.m / 5) + n) * 5 + 60) % 60 }
            Accion { visible: tiempo.datos.doce; Layout.fillWidth: false; Layout.preferredWidth: 64; implicitHeight: 52; fuerte: false; texto: lado.h < 12 ? "a.m." : "p.m."; onPulsado: lado.h = (lado.h + 12) % 24 }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: 7
                Accion {
                    required property int index
                    readonly property int dia: (index + (tiempo.datos.lunes ? 1 : 0)) % 7
                    fuerte: lado.dias.includes(dia)
                    texto: H.DIAS[dia].slice(0, 3)
                    onPulsado: lado.dias = fuerte ? lado.dias.filter(d => d !== dia) : lado.dias.concat([dia])
                }
            }
        }
        Accion { texto: "Agregar alarma · " + H.cuales(lado.dias).toLowerCase(); onPulsado: { tiempo.datos.agregar(lado.h, lado.m, lado.dias); lado.dias = []; } }
    }
}
