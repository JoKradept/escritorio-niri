import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Seccion de un Cajon: el titulo y, a la derecha, acciones de texto ("Agregar"). Lo que se prende o se apaga va en
// una Baldosa. Con `recogido` empieza plegada y el titulo la abre; se recuerda (Plegados). Con `mostrar`, aparece y se va (Aparece).
//   Rubro { titulo: "Salida"; cuenta: 2; acciones: [{ texto: "Buscar", hacer: () => ... }]   Renglon {} }
Aparece {
    id: rubro

    property string titulo: ""
    property bool recogido: false           // asi empieza; se recuerda si el usuario lo cambio
    property bool plegable: recogido
    property string clave: (recogido ? "+" : "") + titulo      // con que nombre se recuerda
    property int cuenta: -1                 // -1: sin numero
    property var acciones: []
    property string ayuda: ""               // explicacion: un icono que la dice al pasar el raton
    default property alias contenido: cuerpo.data

    readonly property bool abierto: !plegable || Plegados.cuales.includes(clave) === recogido
    function tocar() { Plegados.alternar(clave); Sonidos.toca(abierto ? "dropdown-open" : "dropdown-close"); }


    Item {
        Layout.fillWidth: true
        implicitHeight: cabeza.height + cuna.height
        Item {
            id: cabeza
            width: parent.width
            height: 30

            Item {
                id: mando
                readonly property real inclinacion: 0
                readonly property bool suena: true      // tocar() ya pone el sonido (ver Tema.tecla)
                width: fila.width
                height: parent.height
                activeFocusOnTab: rubro.plegable
                Keys.onPressed: e => Tema.tecla(e, mando, () => rubro.tocar())
                Enfoque {}
                Row {
                    id: fila
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    Letra { anchors.verticalCenter: parent.verticalCenter; text: rubro.titulo; osu: 16; peso: Font.Bold; tono: !rubro.plegable || rubro.abierto || area.containsMouse ? "#ffffff" : Tema.panel.contenido }
                    Letra { anchors.verticalCenter: parent.verticalCenter; visible: rubro.cuenta >= 0; text: rubro.cuenta; osu: 16; peso: Font.Bold; tono: "#ffcc22" }
                    Icono {
                        visible: rubro.plegable
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰅀"
                        tono: area.containsMouse ? "#ffffff" : Tema.panel.textoSuave
                        rotation: rubro.abierto ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutQuint } }
                    }
                }
                Suena { target: area; clic: false }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.leftMargin: -8
                    anchors.rightMargin: -8
                    enabled: rubro.plegable
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rubro.tocar()
                }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14
                Icono {
                    visible: rubro.ayuda !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰋽"
                    tam: "chico"
                    tono: queEs.containsMouse ? Tema.texto : Tema.panel.textoSuave
                    MouseArea { id: queEs; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true }
                    Globo { visible: queEs.containsMouse; texto: rubro.ayuda }
                }
                Repeater {
                    model: rubro.acciones
                    Letra {
                        id: accion
                        required property var modelData
                        readonly property real inclinacion: 0
                        text: modelData.texto
                        osu: 14
                        peso: Font.DemiBold
                        tono: zona.containsMouse || activeFocus ? Tema.texto : Tema.panel.textoSuave
                        Behavior on color { Tinte {} }
                        Suena { target: zona }
                        MouseArea {
                            id: zona
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: accion.modelData.hacer()
                        }
                        activeFocusOnTab: true
                        Keys.onPressed: e => Tema.tecla(e, accion, () => accion.modelData.hacer())
                        Enfoque {}
                    }
                }
            }
        }
        // Solo se recorta mientras se mueve: desplegada, el marco del teclado se sale de su orilla.
        Item {
            id: cuna
            y: cabeza.height
            width: parent.width
            height: (cuerpo.implicitHeight > 0 ? cuerpo.implicitHeight + 2 : 0) * Math.max(0, abre.valor)
            visible: abre.valor > 0.004
            enabled: rubro.abierto
            clip: abre.valor < 0.999
            Resorte { id: abre; meta: rubro.abierto ? 1 : 0; dura: 250 }
            ColumnLayout {
                id: cuerpo
                width: parent.width
                spacing: 4
            }
        }
    }
}
