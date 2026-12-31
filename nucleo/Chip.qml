import QtQuick
import qs.nucleo

// Etiqueta redonda. Con `pulsable`, se comporta como boton pequeno.
Item {
    id: chip

    property string texto: ""
    property string icono: ""
    property color tono: Tema.textoSuave
    property bool relleno: false     // fondo de color suave del tono
    property bool elegido: false
    property bool pulsable: false
    property real radio: Tema.radioForma
    signal pulsado

    implicitWidth: fila.implicitWidth + 24
    implicitHeight: 24

    onElegidoChanged: if (elegido) efecto.brincar()
    Apriete { id: efecto; objetivo: chip; presionado: area.pressed }

    Forma {
        anchors.fill: parent
        radius: chip.radio
        color: chip.elegido ? Tema.alfa(Tema.acento, Tema.fichaRelleno)
             : chip.relleno ? Tema.alfa(chip.tono, Tema.fichaRelleno)
             : (area.containsMouse ? Tema.superficie2 : Tema.superficie)
        border.width: chip.elegido || chip.relleno ? Tema.fichaBorde : 0
        border.color: chip.elegido ? Tema.acento : chip.tono
        Behavior on color { Tinte {} }
    }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 6
        Icono {
            visible: chip.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: chip.icono
            tam: "chico"
            tono: chip.elegido ? Tema.acento : chip.tono
        }
        Texto {
            visible: chip.texto !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: chip.texto
            tipo: "mini"
            tono: chip.elegido ? Tema.acento : (chip.relleno ? chip.tono : Tema.texto)
        }
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: chip.pulsable
        hoverEnabled: chip.pulsable
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.pulsado()
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: chip.pulsable
    Keys.onPressed: e => Tema.tecla(e, chip, () => { if (chip.pulsable) chip.pulsado(); })
    Enfoque {}
}
