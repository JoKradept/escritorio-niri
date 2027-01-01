import QtQuick
import qs.nucleo

// Pestanas de texto estilo osu! ("Detalles | Clasificacion"): la activa en texto claro y
// negrita con una linea del tono debajo. opciones: [{ valor, texto }].
Item {
    id: pestanas

    property var opciones: []
    property var valor
    property color tono: Tema.azul
    property bool compacta: false            // como "Detalles | Clasificacion": las de BeatmapDetailsArea
    signal elegido(var valor)

    implicitWidth: fila.implicitWidth
    implicitHeight: fila.implicitHeight

    property Item actual: null
    property bool animar: false
    function elegirItem(it, conAnimacion) { animar = conAnimacion && actual !== null; actual = it; }

    // Linea de la activa: se desliza de una a otra.
    Rectangle {
        visible: pestanas.actual !== null
        x: pestanas.actual ? pestanas.actual.x : 0
        width: pestanas.actual ? pestanas.actual.width : 0
        Behavior on x { enabled: pestanas.animar; NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
        anchors.bottom: parent.bottom
        height: pestanas.compacta ? 2 : 3
        radius: height / 2
        color: pestanas.tono
    }

  Row {
    id: fila
    spacing: pestanas.compacta ? 20 : 22

    Repeater {
        model: pestanas.opciones
        Item {
            id: pestana
            required property var modelData
            readonly property bool activa: modelData.valor === pestanas.valor
            onActivaChanged: if (activa) pestanas.elegirItem(pestana, true)
            Component.onCompleted: if (activa) pestanas.elegirItem(pestana, false)

            implicitWidth: etiqueta.implicitWidth
            implicitHeight: pestanas.compacta ? 22 : 34

            Texto {
                id: etiqueta
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: pestanas.compacta ? -1.5 : 0
                text: pestana.modelData.texto
                tipo: pestanas.compacta ? "control" : "opcion"
                font.weight: pestana.activa ? Font.Bold : Font.Medium
                font.letterSpacing: pestana.activa ? -0.4 : 0
                tono: pestana.activa || area.containsMouse ? Tema.texto : pestanas.compacta ? Tema.contenido : Tema.textoTenue
                Behavior on tono { ColorAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
            }
            Suena { target: area; tipo: "tabselect" }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (!pestana.activa) pestanas.elegido(pestana.modelData.valor)
            }
        }
    }
  }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, pestanas, null, d => pestanas.elegido(Tema.vecino(pestanas.opciones, pestanas.valor, d)))
    Enfoque {}
}
