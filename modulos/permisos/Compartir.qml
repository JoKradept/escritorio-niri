import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.nucleo

// Que pantalla o ventana se comparte.
//   datos: { app, varias, recordar, pantallas: [{ id, puerto, nombre, detalle }], ventanas: [{ id, titulo, app }] }
Dialogo {
    id: dialogo
    required property var dueno
    readonly property var d: dueno.vista ?? ({})
    property var elegidas: []               // ["m:DP-1", "v:12"]

    pantalla: dueno.pantalla
    saliendo: dueno.saliendo
    ancho: 720
    icono: "󰍹"
    tono: Tema.girar("#5933cc")
    titulo: "Compartir pantalla"
    texto: (d.app ? d.app + " quiere" : "Una aplicación quiere") + " ver tu pantalla. Elige qué le muestras."
    si: "Compartir"
    listo: elegidas.length > 0
    onCancelar: dueno.responder({ ok: false })
    onAceptar: dueno.responder({ ok: true, elegidas: elegidas, recordar: recordar.activo })

    function tocar(id) {
        const esta = elegidas.includes(id);
        if (d.varias) elegidas = esta ? elegidas.filter(e => e !== id) : elegidas.concat([id]);
        else elegidas = [id];
    }

    Subtitulo { visible: rep.count > 0; text: "Pantallas"; font.pixelSize: 16 }
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            id: rep
            model: dialogo.d.pantallas ?? []
            Ficha {
                id: monitor
                required property var modelData
                readonly property var pant: Array.from(Quickshell.screens).find(p => p.name === modelData.puerto) ?? null
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.maximumWidth: 326
                implicitHeight: 196
                inclinacion: 0
                tono: Tema.azul
                elegida: dialogo.elegidas.includes("m:" + modelData.id)
                onPulsada: dialogo.tocar("m:" + modelData.id)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4
                    ClippingRectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Tema.radioDentro(monitor.radio, 6)
                        color: Tema.fondoAlto
                        Icono { anchors.centerIn: parent; visible: !foto.hasContent; text: "󰍹"; tam: "gigante"; tono: Tema.textoTenue }
                        // Una foto de como esta ahora, no en vivo.
                        ScreencopyView {
                            id: foto
                            anchors.centerIn: parent
                            captureSource: monitor.pant
                            constraintSize: Qt.size(parent.width, parent.height)
                            live: false
                        }
                    }
                    Texto { Layout.leftMargin: 6; text: monitor.modelData.puerto; tipo: "control"; font.weight: Font.Bold }
                    Texto { Layout.leftMargin: 6; Layout.bottomMargin: 2; Layout.fillWidth: true; text: monitor.modelData.detalle; tipo: "mini" }
                }
            }
        }
    }

    Subtitulo { visible: ventanas.count > 0; text: "Ventanas"; font.pixelSize: 16 }
    Item {
        visible: ventanas.count > 0
        Layout.fillWidth: true
        implicitHeight: Math.min(lista.implicitHeight, 236)
        Recorrido { id: rec; maximo: Math.max(0, lista.implicitHeight - 236) }
        MouseArea { anchors.fill: parent; z: 1; acceptedButtons: Qt.NoButton; onWheel: r => rec.rueda(r) }
        // Recorte recto: el redondo (ClippingRectangle) deja las letras borrosas con escala 1.2.
        Item {
            anchors.fill: parent
            clip: true
            ColumnLayout {
                id: lista
                y: -rec.valor
                width: parent.width - (rec.maximo > 0 ? 14 : 0)
                spacing: 6
                Repeater {
                    id: ventanas
                    model: dialogo.d.ventanas ?? []
                    Ficha {
                        id: fila
                        required property var modelData
                        readonly property var app: DesktopEntries.heuristicLookup(modelData.app)
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.rightMargin: 6
                        implicitHeight: 44
                        tono: Tema.azul
                        elegida: dialogo.elegidas.includes("v:" + modelData.id)
                        onPulsada: dialogo.tocar("v:" + modelData.id)
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 12
                            Item {
                                implicitWidth: 24
                                implicitHeight: 24
                                readonly property string ruta: Quickshell.iconPath(fila.app?.icon || fila.modelData.app, true)
                                IconImage { anchors.fill: parent; visible: parent.ruta !== ""; source: parent.ruta }
                                Icono { anchors.centerIn: parent; visible: parent.ruta === ""; text: "󰖯"; tono: Tema.textoSuave }
                            }
                            Texto { Layout.fillWidth: true; text: fila.modelData.titulo; tipo: "control" }
                            Texto { Layout.maximumWidth: 160; text: fila.app?.name ?? fila.modelData.app; tipo: "mini" }
                        }
                    }
                }
            }
        }
        Rectangle {
            visible: rec.maximo > 0
            anchors.right: parent.right
            width: 5
            radius: 2.5
            height: parent.height * parent.height / Math.max(1, lista.implicitHeight)
            y: (parent.height - height) * (rec.maximo > 0 ? rec.valor / rec.maximo : 0)
            color: Tema.textoTenue
        }
    }
    AjusteInterruptor {
        id: recordar
        visible: dialogo.d.recordar === true
        etiqueta: "Recordar esta elección para esta aplicación"
        onCambiado: v => activo = v
    }
}
