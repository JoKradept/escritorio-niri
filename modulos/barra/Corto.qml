import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Aviso corto: una pastilla abajo, en medio de la pantalla con foco, que se va sola. No se guarda ni recibe clics.
//   Paneles.corto("󰪛", "Mayúsculas prendidas")
Scope {
    id: yo
    property string icono: ""
    property string texto: ""
    property bool visible: false
    property var pantalla: null
    Connections {
        target: Paneles
        function onCorto(icono, texto) {
            yo.icono = icono;
            yo.texto = texto;
            yo.visible = true;
            dura.restart();
            if (!yo.pantalla) foco.preguntar();
        }
    }
    PantallaFoco { id: foco; onHallada: p => yo.pantalla = p }
    Timer { id: dura; interval: 2000; onTriggered: { yo.visible = false; cierra.restart(); } }
    Timer { id: cierra; interval: 300; onTriggered: if (!yo.visible) yo.pantalla = null }

    LazyLoader {
        active: yo.pantalla !== null
        PanelWindow {
            screen: yo.pantalla
            anchors.bottom: true
            margins.bottom: 70
            implicitWidth: 560
            implicitHeight: 70
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-corto"
            mask: Region {}
            Rectangle {
                readonly property bool esta: yo.visible && llego
                property bool llego: false
                Component.onCompleted: llego = true
                anchors.horizontalCenter: parent.horizontalCenter
                y: esta ? 12 : 26
                opacity: esta ? 1 : 0
                Behavior on y { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutQuint } }
                Behavior on opacity { NumberAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
                width: fila.implicitWidth + 44
                height: 46
                radius: 23
                color: Tema.barra.fondo
                Row {
                    id: fila
                    anchors.centerIn: parent
                    spacing: 10
                    Icono { anchors.verticalCenter: parent.verticalCenter; text: yo.icono; tam: "grande"; tono: Tema.barra.acento }
                    Letra { anchors.verticalCenter: parent.verticalCenter; text: yo.texto; osu: 18; peso: Font.DemiBold }
                }
            }
        }
    }
}
