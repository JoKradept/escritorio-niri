import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.nucleo

// Iconos de la bandeja del sistema (Steam, Discord, Syncthing...). Clic: abrir la app.
// Plegada en una flechita: un clic la abre y se vuelve a plegar al irse la barra. Clic derecho: su menu (lo muestra Barra con Menu). Rueda: lo que la app haga con ella.
Row {
    id: bandeja

    signal pedirMenu(var icono, real x)     // x: el centro del icono en la ventana

    spacing: 0
    property bool abierta: false
    readonly property int cuantos: iconos.count
    property bool viva: true            // la barra se ve
    onVivaChanged: if (!viva) abierta = false
    Repeater {
        id: iconos
        model: SystemTray.items
        Item {
            id: uno
            required property SystemTrayItem modelData
            // Una que pide atencion sale aunque este plegada.
            visible: bandeja.abierta || modelData.status === Status.NeedsAttention
            width: 30
            height: 42
            Resorte { id: baja; meta: zona.containsMouse && !zona.pressed ? 2 : 0; tipo: "vivo" }
            Forma {
                anchors.centerIn: parent
                width: 30; height: 30
                color: Tema.alfa(Tema.texto, zona.pressed ? 0.16 : zona.containsMouse ? 0.1 : 0)
                Behavior on color { Tinte {} }
            }
            IconImage {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: baja.valor
                implicitSize: 20
                source: uno.modelData.icon
            }
            Suena { target: zona }
            MouseArea {
                id: zona
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => {
                    const it = uno.modelData;
                    if (e.button === Qt.MiddleButton) it.secondaryActivate();
                    else if ((e.button === Qt.RightButton || it.onlyMenu) && it.hasMenu) {
                        bandeja.pedirMenu(it, uno.mapToItem(null, uno.width / 2, 0).x);
                    } else it.activate();
                }
                onWheel: w => uno.modelData.scroll(w.angleDelta.y / 120, false)
            }
        }
    }
    // Al final, para que no se mueva de debajo del cursor al abrirse.
    BotonArriba {
        implicitWidth: 28
        icono: bandeja.abierta ? "󰅂" : "󰅁"
        texto: bandeja.abierta ? "ocultar" : "segundo plano"
        detalle: iconos.count + (iconos.count === 1 ? " app abierta" : " apps abiertas")
        onPulsado: bandeja.abierta = !bandeja.abierta
    }
}
