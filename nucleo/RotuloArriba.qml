import QtQuick
import Quickshell
import qs.nucleo

// Lo que dice un boton de la barra con el raton encima, como en osu!: el nombre grande y debajo que es
// y su atajo, sueltos sobre el degradado de la barra (ToolbarButton.cs: 22 en negrita, a 5 de la orilla).
// En la mitad derecha de la barra se alinea a la derecha. Si la ventana tiene `rotulos` (la barra), se
// dibuja en esa capa, que va encima de todo; si no, debajo de su boton.
Item {
    id: raiz
    property string titulo: ""
    property string detalle: ""
    property string atajo: ""               // "Super+O"
    property bool mostrar: false

    readonly property Item capa: QsWindow.window?.rotulos ?? null
    property bool aLaDerecha: false
    property real orilla: 0                 // la izquierda o la derecha del boton, en la capa
    readonly property real maximo: 460
    component Sombreada: Letra { tono: "#ffffff"; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.4); elide: Text.ElideRight }

    onMostrarChanged: {
        if (mostrar) {
            const p = parent.mapToItem(null, 0, 0).x, q = parent.mapToItem(null, parent.width, 0).x;
            aLaDerecha = (p + q) / 2 > (QsWindow.window?.width ?? 0) / 2;
            orilla = capa ? (aLaDerecha ? q : p) / capa.scale : aLaDerecha ? parent.width : 0;
        }
        if (capa && mostrar) capa.dueno = raiz;
        else if (capa?.dueno === raiz) capa.dueno = null;
    }

    Column {
        id: rotulo
        parent: raiz.capa ?? raiz
        x: raiz.aLaDerecha ? raiz.orilla - width - 5 : raiz.orilla + 5
        y: raiz.capa ? 5 : raiz.parent.height + 5
        opacity: 0
        visible: opacity > 0
        states: State { when: raiz.mostrar; PropertyChanges { rotulo.opacity: 1 } }
        transitions: [
            Transition { to: ""; NumberAnimation { property: "opacity"; duration: Movimiento.ms(100); easing.type: Easing.OutQuad } },
            Transition { NumberAnimation { property: "opacity"; duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
        ]

        Sombreada {
            anchors.right: raiz.aLaDerecha ? parent.right : undefined
            width: Math.min(implicitWidth, raiz.maximo)
            text: raiz.titulo
            osu: 22
            peso: Font.Bold
        }
        Row {
            anchors.right: raiz.aLaDerecha ? parent.right : undefined
            spacing: 5
            Sombreada {
                visible: text !== ""
                width: Math.min(implicitWidth, raiz.maximo)
                text: raiz.detalle
                osu: 16
            }
            Repeater {
                model: raiz.atajo === "" ? [] : raiz.atajo.split("+")
                Rectangle {
                    required property string modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: tecla.implicitWidth + 10
                    height: tecla.implicitHeight + 1
                    radius: 3
                    color: Qt.rgba(0, 0, 0, 0.7)
                    Letra { id: tecla; x: 5; text: parent.modelData.toUpperCase(); osu: 12; peso: Font.Bold; tono: "#aaaaaa" }
                }
            }
        }
    }
}
