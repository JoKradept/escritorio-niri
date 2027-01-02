import QtQuick
import QtQuick.Layouts
import qs.nucleo
import "hora.js" as H

// El panel: la hora arriba, las pestanas y lo de cada una. Esc o un clic afuera lo cierran; Tab cambia de control.
Hoja {
    id: hoja
    property var datos
    property var clima
    screen: datos.pantalla
    arriba: Paneles.hayBarra ? Tema.altoBarra(datos.pantalla) : 0
    readonly property Colores colores: Colores { tono: 333 }        // rosa: los controles de adentro lo toman de aqui

    property date ahora: new Date()
    Timer { running: true; repeat: true; interval: 1000; onTriggered: { const d = new Date(); if (d.getMinutes() !== hoja.ahora.getMinutes()) hoja.ahora = d; } }

    onSaliendoChanged: Paneles.bajoBarra = !saliendo
    Component.onCompleted: { Paneles.modos = []; Paneles.bajoBarra = true; clima.ver(); }
    Component.onDestruction: if (Paneles.activo === "" || Paneles.activo === "hora") Paneles.bajoBarra = false
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) { datos.cerrar(); e.accepted = true; }
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Right) { datos.pestana = datos.pestana === "hoy" ? "tiempo" : "hoy"; Sonidos.clic("tabselect"); e.accepted = true; }
    }

    Resorte { id: velo; inicio: 0; meta: hoja.saliendo ? 0 : 1; dura: 500 }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: Math.min(1, 0.6 * Tema.sombra("hora.sombra")) * Math.max(0, velo.valor) }
    MouseArea { anchors.fill: parent; onClicked: hoja.datos.cerrar() }

    Olas {
        width: Math.round(parent.width * 0.85)
        height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter
        tinta: hoja.colores
        dentro: !hoja.saliendo
        opacity: hoja.saliendo ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.InQuint } }

        Rectangle {
            anchors.fill: parent
            color: hoja.colores.fondo
            MouseArea { anchors.fill: parent; onPressed: hoja.forceActiveFocus() }

            Rectangle {
                id: cabeza
                width: parent.width
                height: 108
                color: hoja.colores.fondoAlto
                Triangulos { anchors.fill: parent; semilla: "hora"; tono: hoja.colores.fondoMedio; cantidad: 12 }
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 50
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 20
                    Letra { id: grande; text: H.hora(hoja.ahora.getHours(), hoja.ahora.getMinutes(), hoja.datos.doce); osu: 58; peso: Font.Bold }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Letra { text: H.largo(hoja.ahora.getTime()); osu: 20; peso: Font.DemiBold }
                        Letra { text: "Semana " + H.semana(hoja.ahora.getTime()); osu: 16; peso: Font.Medium; tono: hoja.colores.textoSuave }
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 50
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    visible: hoja.clima.quiere && hoja.clima.datos !== null
                    Icono { anchors.verticalCenter: parent.verticalCenter; text: hoja.clima.datos?.ahora.i ?? ""; tam: "gigante"; tono: Tema.amarillo }
                    Letra { anchors.verticalCenter: parent.verticalCenter; text: (hoja.clima.datos?.ahora.g ?? "") + "°"; osu: 42; peso: Font.DemiBold }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Letra { text: hoja.clima.datos?.ahora.t ?? ""; osu: 16; peso: Font.DemiBold }
                        Letra {
                            readonly property int ll: hoja.clima.datos?.llueve ?? -1
                            text: ll >= 0 ? "Lluvia a las " + H.hora(ll, 0, hoja.datos.doce) : hoja.clima.ciudad?.n ?? ""
                            osu: 14; peso: Font.Medium; tono: hoja.colores.textoSuave
                        }
                    }
                }
            }
            Rectangle {
                id: tiras
                y: cabeza.height
                width: parent.width
                height: 44
                color: hoja.colores.fondoMedio
                Pestanas {
                    x: 50
                    anchors.bottom: parent.bottom
                    tono: hoja.colores.acento
                    opciones: [{ valor: "hoy", texto: "Hoy" }, { valor: "tiempo", texto: "Tiempo" }]
                    valor: hoja.datos.pestana
                    onElegido: v => hoja.datos.pestana = v
                }
            }

            component Hojita: Flickable {
                id: cual
                property string clave
                property real va: hoja.datos.pestana === clave ? 1 : 0
                Behavior on va { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
                property alias pieza: carga.sourceComponent
                y: tiras.y + tiras.height
                width: parent.width
                height: parent.height - y
                opacity: va
                visible: va > 0.004
                enabled: hoja.datos.pestana === clave
                clip: true
                contentHeight: carga.height + 48
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                Loader { id: carga; x: 50; y: 24; width: cual.width - 100; height: Math.max(implicitHeight, cual.height - 48); active: cual.visible }
            }
            Hojita { clave: "hoy"; pieza: Hoy { datos: hoja.datos; clima: hoja.clima; ahora: hoja.ahora } }
            Hojita { clave: "tiempo"; pieza: Tiempo { datos: hoja.datos } }
        }
    }
}
