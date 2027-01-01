import QtQuick
import qs.nucleo

// Boton recto de los ajustes de osu! (RoundedButton y el de FormButton): liso, con triangulos de linea.
Item {
    id: boton
    property string texto: ""
    property string icono: ""
    property color tono: Tema.panel.boton
    property bool habilitado: true
    property string sonido: "button"        // ver Suena
    signal pulsado
    readonly property real inclinacion: 0   // para Enfoque
    readonly property real radio: 5

    implicitWidth: letrero.implicitWidth + 32
    implicitHeight: 40
    opacity: habilitado ? 1 : 0.5

    Apriete { baja: 4000; objetivo: boton; presionado: area.pressed }
    Rectangle {
        anchors.fill: parent
        radius: boton.radio
        color: area.containsMouse ? Tema.claro(boton.tono, 0.2) : boton.tono
        Behavior on color { ColorAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
    }
    Triangulos { anchors.fill: parent; radio: boton.radio; semilla: boton.texto; relleno: false; cantidad: 3; tono: Tema.claro(boton.tono, 0.25); mover: true }
    Row {
        id: letrero
        anchors.centerIn: parent
        spacing: 6
        Icono { visible: boton.icono !== ""; anchors.verticalCenter: parent.verticalCenter; text: boton.icono; tono: "#ffffff" }
        LetraSombra { visible: boton.texto !== ""; anchors.verticalCenter: parent.verticalCenter; text: boton.texto; osu: 16; peso: Font.Black; tono: "#ffffff" }
    }
    Destello { id: destello; radius: boton.radio }
    Suena { target: area; tipo: boton.sonido }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: boton.habilitado
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { destello.dar(); boton.pulsado(); }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: boton.habilitado
    Keys.onPressed: e => Tema.tecla(e, boton, () => { if (boton.habilitado) boton.pulsado(); })
    Enfoque {}
}
