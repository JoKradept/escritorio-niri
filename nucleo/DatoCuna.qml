import QtQuick
import qs.nucleo

// Icono y valor de la ficha de osu! ("▷ 170.452", "♡ 903"). Con `conFondo` lleva su caja oscura
// inclinada; con `pulsable` responde al raton (el corazon).
Item {
    id: dato
    property string icono: ""
    property string texto: ""
    property bool conFondo: false
    property bool pulsable: false
    property bool activo: false
    property color tono: Tema.rosa          // del icono, si esta activo
    property real margen: 10
    signal pulsado

    implicitHeight: 28
    implicitWidth: fila.implicitWidth + (conFondo ? margen + 10 : 0)
    onActivoChanged: brinca.brincar()

    Forma {
        visible: dato.conFondo
        anchors.fill: parent
        radius: 5
        color: dato.pulsable && area.containsMouse ? Tema.alfa(Tema.superficie2, 0.8) : Qt.rgba(0, 0, 0, 0.2)
        Behavior on color { Tinte {} }
    }
    Row {
        id: fila
        x: dato.conFondo ? dato.margen : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        Icono {
            id: glifo
            anchors.verticalCenter: parent.verticalCenter
            text: dato.icono
            tono: dato.activo ? dato.tono : Tema.contenido
            Behavior on tono { Tinte {} }
            Apriete { id: brinca; objetivo: glifo; presionado: area.pressed; minimo: 0.8 }
        }
        Letra { anchors.verticalCenter: parent.verticalCenter; text: dato.texto; osu: 18; peso: Font.DemiBold; tono: Tema.contenido }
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
