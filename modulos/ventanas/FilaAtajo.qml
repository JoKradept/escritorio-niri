import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.nucleo
import "atajos.js" as A

// Un atajo:  Abrir la vista general ............ [Super] [I]
// Clic en sus teclas: espera las nuevas y las cambia en la configuracion de niri. Esc o clic fuera: las deja igual.
Item {
    id: fila
    property string etiqueta: ""
    property string palabras: ""
    property var combos: []
    property var crudas: []
    property int espera: -1                 // cual de sus combinaciones espera teclas
    property string nota: ""

    function soltar() { espera = -1; }
    function probar(e) {
        e.accepted = true;
        if (e.key === Qt.Key_Escape && e.modifiers === Qt.NoModifier) { nota = ""; soltar(); return; }
        const r = A.presionadas(e.key, e.modifiers, e.nativeScanCode);
        if (!r) return;
        nota = r.falta ?? "";
        if (!r.teclas) return;
        if (r.teclas !== crudas[espera]) { nota = "…"; NiriAjustes.cambiarAtajo(crudas[espera], r.teclas); }
        soltar();
    }
    Connections {
        target: NiriAjustes
        enabled: fila.nota === "…"
        function onAtajosChanged() { fila.nota = NiriAjustes.errorAtajo; }
    }
    // Mientras espera, niri no usa sus atajos: las teclas llegan aqui.
    ShortcutInhibitor { window: fila.QsWindow.window; enabled: fila.espera >= 0 }
    Item { id: oido; Keys.onPressed: e => fila.probar(e); Keys.onShortcutOverride: e => e.accepted = true; onFocusChanged: if (!focus) fila.soltar() }

    Layout.fillWidth: true
    implicitWidth: 420
    implicitHeight: Math.max(40, letra.implicitHeight + 16, teclas.implicitHeight + 14)

    FondoRenglon { anchors.fill: parent; enfocado: fila.espera >= 0 }
    Column {
        id: letra
        x: 16
        width: teclas.x - 24
        anchors.verticalCenter: parent.verticalCenter
        Texto { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: fila.etiqueta; tipo: "control" }
        Texto { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: fila.nota; tipo: "detalle"; color: Tema.aviso }
    }
    Column {
        id: teclas
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Repeater {
            model: fila.combos
            MouseArea {
                id: combo
                required property var modelData
                required property int index
                readonly property bool espera: fila.espera === index
                anchors.right: parent.right
                width: fichas.width
                height: 22
                enabled: (fila.crudas[index] ?? "") !== ""
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (espera) fila.soltar(); else { fila.nota = ""; oido.forceActiveFocus(); fila.espera = index; }
                Row {
                    id: fichas
                    spacing: 3
                    Repeater {
                        model: combo.espera ? ["Presiona las teclas…"] : combo.modelData
                        Rectangle {
                            required property string modelData
                            width: Math.max(22, nombre.implicitWidth + 12)
                            height: 22
                            radius: 5
                            color: combo.espera || combo.containsMouse ? Tema.panel.borde : Tema.superficie2
                            Behavior on color { Tinte {} }
                            Texto { id: nombre; anchors.centerIn: parent; textFormat: Text.PlainText; text: parent.modelData; tipo: "detalle"; color: Tema.contenido }
                        }
                    }
                }
            }
        }
    }
}
