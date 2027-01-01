pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland

// Una ventana por pantalla que siempre existe y aloja los paneles (Hoja). Crear una ventana detiene toda la UI unos
// 30-45 ms en NVIDIA, y cada una sube otra vez sus letras y texturas. Vacia mide 1x1 y va hasta atras: no estorba.
Singleton {
    id: lienzos

    property var hojas: []
    function entra(h) { hojas = [...hojas, h]; }
    function sale(h) { hojas = hojas.filter(x => x !== h); }
    function de(pantalla) { return ventanas.instances.find(v => v.modelData === pantalla)?.suelo ?? null; }

    Variants {
        id: ventanas
        model: Quickshell.screens
        PanelWindow {
            id: ventana
            required property var modelData
            readonly property alias suelo: suelo
            readonly property var mias: lienzos.hojas.filter(h => h.screen === modelData)
            readonly property var vivas: mias.filter(h => !h.saliendo)
            readonly property bool abierta: mias.length > 0

            screen: modelData
            anchors { top: true; left: true; right: ventana.abierta; bottom: ventana.abierta }
            implicitWidth: 1
            implicitHeight: 1
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            // Si lo unico que no se esta yendo es el velo, una capa abajo: en la misma tapa a las ventanitas privadas.
            WlrLayershell.layer: !abierta ? WlrLayer.Background : vivas.length > 0 && !vivas.some(h => h.toca) ? WlrLayer.Top : WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-lienzo"
            WlrLayershell.keyboardFocus: vivas.some(h => !h.sinTeclado) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region { item: ventana.vivas.filter(h => h.toca).pop()?.toca ?? null }
            // Lo de atras, borroso. Lo hace niri.
            BackgroundEffect.blurRegion: vivas.some(h => h.difuso) ? completa : null
            Region { id: completa; item: ventana.vivas.find(h => h.difuso) ?? null }
            Item { id: suelo }
            // Qt guarda unos 40 MB de lo que se dibujo hasta que la ventana muere: con 10 s vacia se rehace.
            visible: !rehacer.running
            onAbiertaChanged: if (abierta) vacia.stop(); else vacia.restart()
            Timer { id: vacia; interval: 10000; onTriggered: rehacer.restart() }
            Timer { id: rehacer; interval: 30 }
        }
    }
}
