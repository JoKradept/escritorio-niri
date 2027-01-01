import QtQuick
import qs.nucleo

// Boton de la barra superior de osu!: solo el icono y, en el activo, una rayita debajo.
//   BotonBarra { icono: "󰋜"; texto: "Inicio"; activo: true; onPulsado: ... }
// `texto` sale en un globo con el raton encima. `cuenta` > 0 pone un numerito en la esquina.
Item {
    id: boton

    property string icono: ""
    property string texto: ""
    property bool activo: false
    property int cuenta: 0
    property string tam: "grande"           // del icono (ver Icono)
    property color tono: Tema.lima          // color del icono cuando esta activo
    property color tonoReposo: Tema.textoSuave   // y cuando no (sobre un encabezado de color: oscuro)
    signal pulsado

    implicitWidth: 44
    implicitHeight: 44

    Rectangle {
        anchors.fill: parent
        radius: Tema.radioForma
        color: Tema.alfa(Tema.texto, area.containsMouse ? 0.1 : boton.activo ? 0.05 : 0)
        Behavior on color { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
    }

    Item {
        id: dibujo
        anchors.centerIn: parent
        width: glifo.width
        height: glifo.height
        Apriete { id: efecto; objetivo: dibujo; presionado: area.pressed; minimo: 0.75 }
        Icono {
            id: glifo
            text: boton.icono
            tam: boton.tam
            tono: boton.activo ? boton.tono : area.containsMouse ? Tema.texto : boton.tonoReposo
            Behavior on tono { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
        }
    }

    // Rayita de la activa: crece desde el centro.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: Math.max(0, raya.valor)
        height: 3
        radius: 1.5
        color: Tema.texto
        visible: width > 0.5
        Resorte { id: raya; meta: boton.activo ? 24 : 0; tipo: "vivo" }
    }

    Numerito { cuenta: boton.cuenta }

    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: boton.pulsado()
    }
    Globo { visible: area.containsMouse; texto: boton.texto }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { boton.pulsado(); })
    Enfoque {}
}
