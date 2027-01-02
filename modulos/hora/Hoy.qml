import QtQuick
import QtQuick.Layouts
import qs.nucleo
import "hora.js" as H

// Pestana «Hoy»: el clima en una franja y, debajo, el calendario a todo lo ancho.
ColumnLayout {
    id: hoy
    property var datos
    property var clima
    property date ahora
    readonly property Colores tinta: Tema.coloresDe(hoy)
    spacing: 20
    component Accion: AccionNota { inclinacion: 0; fuerte: true; tono: hoy.tinta.acento; implicitHeight: 34 }

    readonly property double dia: new Date(ahora.getFullYear(), ahora.getMonth(), ahora.getDate()).getTime()
    property int anio: ahora.getFullYear()
    property int mes: ahora.getMonth()
    property double elegido: 0
    readonly property var dias: H.mes(anio, mes, datos.lunes)
    function mover(n) { const d = new Date(anio, mes + n, 1); anio = d.getFullYear(); mes = d.getMonth(); }

    // ---- clima: las horas que siguen y, a la derecha, los dias
    RowLayout {
        visible: hoy.clima.quiere && hoy.clima.datos === null
        spacing: 16
        Letra { text: !hoy.clima.ciudad ? "Elige tu ciudad para ver el clima." : hoy.clima.error || "Buscando el clima…"; osu: 16; peso: Font.Medium; tono: hoy.tinta.textoSuave }
        Accion { visible: !hoy.clima.ciudad; texto: "Elegir ciudad"; onPulsado: Secciones.abrir("hora") }
    }
    component Rato: ColumnLayout {
        property string titulo
        property string icono
        property string grados
        property string minimo: ""
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 4
        Letra { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: titulo; osu: 14; peso: Font.Medium; tono: hoy.tinta.textoSuave }
        Icono { Layout.alignment: Qt.AlignHCenter; text: icono; tam: "titulo"; tono: hoy.tinta.acento }
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6
            Letra { text: grados; osu: 17; peso: Font.DemiBold }
            Letra { visible: minimo !== ""; text: minimo; osu: 17; peso: Font.Medium; tono: hoy.tinta.textoTenue }
        }
    }
    RowLayout {
        visible: hoy.clima.quiere && hoy.clima.datos !== null
        Layout.fillWidth: true
        Layout.fillHeight: false
        spacing: 0
        Repeater {
            model: hoy.clima.datos?.horas.slice(1) ?? []
            Rato { required property var modelData; titulo: H.hora(modelData.h, 0, hoy.datos.doce).replace(":00 ", " "); icono: modelData.i; grados: modelData.g + "°" }
        }
        Rectangle { Layout.fillHeight: true; Layout.leftMargin: 12; Layout.rightMargin: 12; implicitWidth: 2; radius: 1; color: hoy.tinta.superficie2 }
        Repeater {
            model: hoy.clima.datos?.dias ?? []
            Rato { required property var modelData; required property int index; titulo: index === 0 ? "hoy" : H.DIAS[modelData.d].slice(0, 3); icono: modelData.i; grados: modelData.max + "°"; minimo: modelData.min + "°" }
        }
    }

    // ---- calendario
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Letra { text: H.MESES[hoy.mes][0].toUpperCase() + H.MESES[hoy.mes].slice(1) + " " + hoy.anio; osu: 26; peso: Font.Bold }
            Letra {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                text: hoy.elegido > 0 ? H.largo(hoy.elegido, true) + ": " + H.distancia(hoy.elegido, hoy.ahora.getTime()) : ""
                osu: 16; peso: Font.Medium; tono: hoy.tinta.textoSuave; elide: Text.ElideRight
            }
            Accion {
                visible: hoy.anio !== hoy.ahora.getFullYear() || hoy.mes !== hoy.ahora.getMonth()
                texto: "Hoy"
                onPulsado: { hoy.anio = hoy.ahora.getFullYear(); hoy.mes = hoy.ahora.getMonth(); }
            }
            BotonBarra { implicitWidth: 36; implicitHeight: 36; icono: "󰅁"; texto: "Mes anterior"; onPulsado: hoy.mover(-1) }
            BotonBarra { implicitWidth: 36; implicitHeight: 36; icono: "󰅂"; texto: "Mes siguiente"; onPulsado: hoy.mover(1) }
        }
        Row {
            spacing: reja.spacing
            Repeater {
                model: 7
                Letra {
                    required property int index
                    width: reja.ancho
                    leftPadding: 10
                    text: H.DIAS[(index + (hoy.datos.lunes ? 1 : 0)) % 7]
                    osu: 14; peso: Font.DemiBold; tono: hoy.tinta.textoSuave
                }
            }
        }
        // En una caja: la reja mide lo que sus casillas, y ellas lo que la reja.
        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true
          implicitHeight: reja.filas * 52
          Grid {
            id: reja
            readonly property int filas: hoy.dias.length / 7
            readonly property real ancho: (width - 6 * spacing) / 7
            readonly property real alto: (height - (filas - 1) * spacing) / filas
            anchors.fill: parent
            columns: 7
            spacing: 4
            WheelHandler {
                property real junta: 0
                onWheel: e => { junta += e.angleDelta.y; const n = Math.trunc(junta / 120); junta -= n * 120; if (n !== 0) hoy.mover(-n); }
            }
            Repeater {
                model: hoy.dias
                Rectangle {
                    id: casilla
                    required property double modelData
                    readonly property date d: new Date(modelData)
                    readonly property bool esHoy: modelData === hoy.dia
                    readonly property bool suyo: d.getMonth() === hoy.mes
                    width: reja.ancho
                    height: reja.alto
                    radius: 6
                    color: toque.containsMouse ? hoy.tinta.superficie : suyo ? hoy.tinta.fondoMedio : Qt.darker(hoy.tinta.fondoMedio, 1.18)
                    border.width: hoy.elegido === modelData ? 2 : 0
                    border.color: hoy.tinta.acento
                    Rectangle {
                        x: 6; y: 6
                        width: 30; height: 30
                        radius: 15
                        color: casilla.esHoy ? hoy.tinta.acento : "transparent"
                        Letra {
                            anchors.centerIn: parent
                            text: casilla.d.getDate()
                            osu: 18; peso: casilla.esHoy ? Font.Bold : Font.DemiBold
                            tono: casilla.esHoy ? "#000000" : casilla.suyo ? "#ffffff" : hoy.tinta.textoTenue
                        }
                    }
                    Suena { target: toque }
                    MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hoy.elegido = hoy.elegido === casilla.modelData ? 0 : casilla.modelData }
                }
            }
          }
        }
    }
}
