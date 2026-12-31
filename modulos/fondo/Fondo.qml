import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Modulo "fondo": en cada pantalla, debajo de las ventanas, triangulos, un color o una imagen.
Scope {
    AjustesFondo {}
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: ventana
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            readonly property string tipo: Preferencias.leer("fondo.tipo", "triangulos")
            readonly property string ruta: tipo === "imagen" ? Preferencias.leer("fondo.imagen", "") : ""
            color: tipo === "color" ? Tema.fondoColor : Tema.gris("#1d171b")
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "escritorio-fondo"
            mask: Region {}

            // Tambien si la imagen no se puede leer (borrada, disco sin montar).
            Loader {
                anchors.fill: parent
                active: ventana.tipo === "triangulos" || (ventana.tipo === "imagen" && (ventana.ruta === "" || (foto.item !== null && foto.item.status === Image.Error)))
                sourceComponent: FondoTriangulos { nombre: ventana.modelData.name }
            }
            Loader {
                id: foto
                anchors.fill: parent
                active: ventana.ruta !== ""
                sourceComponent: Image {
                    readonly property string acomodo: Preferencias.leer("fondo.acomodo", "llenar")
                    readonly property real desenfoque: Preferencias.leer("fondo.desenfoque", 0)
                    // Se lee ya reducida; desenfocada admite aun menos puntos. Quieta: el efecto no se repite.
                    readonly property real puntos: (ventana.modelData.devicePixelRatio || 1) / (1 + 3 * desenfoque)
                    source: "file://" + ventana.ruta.split("/").map(encodeURIComponent).join("/")
                    sourceSize: Qt.size(Math.ceil(ventana.width * puntos), Math.ceil(ventana.height * puntos))
                    fillMode: acomodo === "ajustar" ? Image.PreserveAspectFit : acomodo === "centrar" ? Image.Pad : Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    clip: true
                    layer.enabled: desenfoque > 0
                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blur: foto.item ? foto.item.desenfoque : 0
                        blurMax: 48
                        autoPaddingEnabled: false
                    }
                    Rectangle { anchors.fill: parent; color: "#000000"; opacity: Preferencias.leer("fondo.oscurecer", 0) }
                }
            }
        }
    }
}
