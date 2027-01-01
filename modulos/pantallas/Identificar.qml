import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo
import "util.js" as Util

// Letrero grande en cada pantalla con su nombre, por unos segundos. No recibe clics.
Scope {
    id: identificar

    property bool activo: false
    function mostrar() {
        activo = true;
        reloj.restart();
    }

    // qs -c escritorio ipc call identificar mostrar
    IpcHandler {
        target: "identificar"
        function mostrar(): void { identificar.mostrar(); }
    }

    Timer {
        id: reloj
        interval: 3500
        onTriggered: identificar.activo = false
    }

    LazyLoader {
        active: identificar.activo

        Variants {
            model: Quickshell.screens

            PanelWindow {
                id: letrero
                required property var modelData
                readonly property var info: Servicio.pantallas.find(p => p.puerto === modelData.name) ?? null

                screen: modelData
                anchors { top: true; left: true }
                margins { top: 40; left: 40 }
                // La tarjeta inclinada sale por los lados: la ventana deja ese margen.
                readonly property real holgura: Tema.inclinacion * caja.implicitHeight / 2 + 2
                implicitWidth: caja.implicitWidth + 2 * holgura
                implicitHeight: caja.implicitHeight
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                mask: Region {}
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                WlrLayershell.namespace: "escritorio-identificar"

                Item {
                    id: caja
                    x: letrero.holgura
                    width: implicitWidth
                    height: implicitHeight
                    implicitWidth: columna.implicitWidth + 80
                    implicitHeight: columna.implicitHeight + 48

                    Tarjeta {
                        anchors.fill: parent
                        tono: Tema.panel.acento
                    }

                    ColumnLayout {
                        id: columna
                        anchors.centerIn: parent
                        spacing: 4

                        RowLayout {
                            spacing: 14
                            Icono {
                                text: letrero.info && letrero.info.laptop ? "󰌢" : "󰍹"
                                tam: "gigante"
                                tono: Tema.panel.acento
                            }
                            Texto {
                                text: letrero.modelData.name
                                tipo: "gigante"
                            }
                            Icono {
                                visible: letrero.info !== null && letrero.info.principal
                                text: "󰓎"
                                tam: "enorme"
                                tono: Tema.aviso
                            }
                        }
                        Texto {
                            text: Util.nombre(letrero.info)
                            tipo: "subtitulo"
                            tono: Tema.panel.textoSuave
                        }
                    }
                }
            }
        }
    }
}
