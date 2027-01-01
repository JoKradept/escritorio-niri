import QtQuick
import qs.nucleo

// Boton inclinado de osu! (ShearedButton y ShearedToggleButton): orilla que se aclara hacia abajo, se
// aclara con el raton y da un destello al pulsarlo. `marcado` y `primario`: lleno de `tono`.
Item {
    id: boton

    property string texto: ""
    property string icono: ""
    property bool primario: false
    property color tono: Tema.acento
    property real radio: 7
    property bool peligro: false
    property bool habilitado: true
    property bool marcado: false
    property bool alternable: false         // se queda marcado: suena distinto al prender y al apagar
    property bool relieve: true             // orilla clara abajo; false: liso
    property bool sombra: false
    signal pulsado

    readonly property bool lleno: primario || marcado
    function segun(c) { return !habilitado ? Tema.oscuro(c, 1) : area.containsMouse ? Tema.claro(c, 0.2) : c; }
    property color cuerpo: segun(lleno ? tono : Tema.superficie)
    property color orilla: !relieve ? cuerpo : segun(lleno ? Tema.mezcla(tono, "#ffffff", 0.33) : Tema.degradadoRelieve(false))
    property color letra: lleno ? Tema.fondoAlto : peligro ? Tema.peligro : Tema.texto
    Behavior on cuerpo { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }
    Behavior on orilla { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }
    Behavior on letra { ColorAnimation { duration: Movimiento.ms(150); easing.type: Easing.OutQuint } }

    implicitWidth: fila.implicitWidth + (texto === "" ? 22 : 30)
    implicitHeight: 34

    Apriete { objetivo: boton; presionado: area.pressed }

    Relieve {
        anchors.fill: parent
        radius: boton.radio
        sombra: boton.sombra
        arriba: boton.cuerpo
        abajo: boton.orilla
    }
    Forma {
        anchors.fill: parent
        anchors.margins: Tema.huecoRelieve
        radius: boton.radio - Tema.huecoRelieve
        color: boton.cuerpo
    }
    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 8
        opacity: boton.habilitado ? 1 : 0.6
        Icono {
            visible: boton.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: boton.icono
            tono: boton.letra
        }
        LetraSombra {
            visible: boton.texto !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: boton.texto
            osu: 17
            peso: Font.Medium
            style: boton.lleno ? Text.Normal : Text.Raised
            tono: boton.letra
        }
    }
    Destello { id: destello; radius: boton.radio }

    Suena { target: area; tipo: "button" }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: boton.habilitado
        cursorShape: Qt.PointingHandCursor
        onClicked: { destello.dar(); boton.pulsado(); }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { if (boton.habilitado) boton.pulsado(); })
    Enfoque {}
}
