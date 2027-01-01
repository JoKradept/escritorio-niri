import QtQuick
import qs.nucleo

// Icono y valor de la ficha de osu! (Statistic: "▷ 170.452"). Con `conFondo` lleva su caja oscura inclinada;
// con `pulsable` es el de favorita (FavouriteButton): se marca con `activo`.
Item {
    id: dato
    property string icono: ""
    property string texto: ""
    property alias letra: corazon.letra     // tamano del icono
    property bool conFondo: false
    property bool pulsable: false
    property bool activo: false
    property color tono: Tema.rosa          // del icono y el texto, si esta activo
    property real margen: 10
    signal pulsado

    implicitHeight: 30
    onActivoChanged: if (activo) brilla.restart()
    implicitWidth: fila.implicitWidth + (conFondo ? margen + 10 : 0)

    Forma {
        visible: dato.conFondo
        anchors.fill: parent
        radius: 5
        color: dato.activo ? Qt.rgba(0.21, 0.09, 0.143, 0.5) : Qt.rgba(0, 0, 0, 0.2)        // Pink4 a la mitad
        Behavior on color { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
    }
    Forma {
        visible: opacity > 0
        anchors.fill: parent
        radius: 5
        color: "#1affffff"
        opacity: area.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
    }
    // Al marcarla: en osu! es un circulo que crece recortado por la caja; en una decima ya la llena.
    Forma {
        id: luz
        anchors.fill: parent
        radius: 5
        color: "#ffffff"
        opacity: 0
        visible: opacity > 0
        SequentialAnimation {
            id: brilla
            PauseAnimation { duration: Movimiento.ms(100) }
            NumberAnimation { target: luz; property: "opacity"; from: 0.35; to: 0; duration: Movimiento.ms(1400); easing.type: Easing.OutCubic }
        }
    }
    Row {
        id: fila
        x: dato.conFondo ? dato.margen : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Corazon {
            id: corazon
            anchors.verticalCenter: parent.verticalCenter
            icono: dato.icono
            activo: dato.activo
            color: dato.activo ? dato.tono : Tema.contenido
        }
        Letra {
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -0.5
            width: Math.max(implicitWidth, !dato.conFondo ? 0 : dato.pulsable ? 25 : 50)
            horizontalAlignment: Text.AlignHCenter
            text: dato.texto
            osu: 18
            peso: Font.Bold
            font.letterSpacing: -0.4
            tono: dato.activo ? dato.tono : Tema.contenido
            Behavior on tono { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
        }
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: dato.pulsable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: dato.pulsado()
    }
}
