import QtQuick
import qs.nucleo

Item {
    id: boton

    property string texto: ""
    property string icono: ""
    property bool primario: false
    property color tono: Tema.acento   // color del boton primario
    property real radio: Tema.radioForma
    property bool peligro: false
    property bool habilitado: true
    // Boton que se queda marcado ("Mostrar mapas convertidos"): relleno suave y borde del tono.
    property bool marcado: false
    // Boton de prender/apagar estilo osu!: apagado se ve en relieve (dos capas: la de afuera
    // con degradado que se aclara abajo y la de adentro, un hueco mas chica, de color normal);
    // prendido con el relleno del tono.
    property bool alternable: false
    // Tipo "relieve" para cualquier boton (los alternables lo usan al estar apagados).
    property bool relieve: false
    readonly property bool enRelieve: (relieve || alternable) && !marcado && !primario
    readonly property real huecoRelieve: Tema.huecoRelieve
    property bool sombra: false
    signal pulsado

    implicitWidth: fila.implicitWidth + (texto === "" ? 22 : 34)
    implicitHeight: 34
    opacity: habilitado ? 1 : 0.4

    // Se aprieta al presionar y rebota al soltar.
    Apriete { objetivo: boton; presionado: area.pressed }

    // Capa de afuera del relieve: degradado, normal arriba y claro abajo.
    Relieve {
        visible: boton.enRelieve
        anchors.fill: parent
        radius: boton.radio
        encima: area.containsMouse
    }

    Forma {
        anchors.fill: parent
        // En relieve es la capa de adentro: un hueco mas chica, con su radio concentrico.
        anchors.margins: boton.enRelieve ? boton.huecoRelieve : 0
        radius: boton.enRelieve ? Tema.radioDentro(boton.radio, boton.huecoRelieve) : boton.radio
        sombra: boton.sombra
        color: boton.primario ? (area.containsMouse ? Qt.lighter(boton.tono, 1.08) : boton.tono)
             : boton.marcado ? Tema.alfa(boton.tono, area.containsMouse ? 0.28 : Tema.fichaRelleno)
                              : (area.containsMouse ? Tema.superficie2 : Tema.superficie)
        border.width: boton.marcado && !boton.primario ? Tema.fichaBorde : 0
        border.color: boton.tono
        Behavior on color { Tinte {} }
    }

    // Primario: un destello recorre el boton al entrar el raton.
    Forma {
        visible: boton.primario
        anchors.fill: parent
        radius: boton.radio
        color: "transparent"
        clip: true
        Rectangle {
            id: destello
            x: -width
            width: 34
            height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.45) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
            }
            NumberAnimation on x {
                id: pasar
                running: false
                from: -destello.width; to: boton.width; duration: Movimiento.ms(420); easing.type: Easing.OutCubic
            }
        }
    }

    // Al hacer clic, un destello que se apaga (como los botones de osu!).
    Forma {
        id: chispa
        anchors.fill: parent
        radius: boton.radio
        color: "#ffffff"
        opacity: 0
        visible: opacity > 0
        NumberAnimation on opacity { id: chispazo; running: false; from: 0.28; to: 0; duration: Movimiento.ms(380); easing.type: Easing.OutCubic }
    }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 8

        Icono {
            visible: boton.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: boton.icono
            tono: etiqueta.tono
            // Con el raton encima el dibujo crece un poco, con rebote.
            scale: asoma.valor
            Resorte { id: asoma; meta: area.containsMouse ? 1.14 : 1; tipo: "vivo" }
        }
        Texto {
            id: etiqueta
            visible: boton.texto !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: boton.texto
            tipo: "boton"
            tono: boton.primario ? Tema.textoSobreColor
                : boton.peligro ? Tema.peligro
                : boton.marcado ? boton.tono : Tema.texto
        }
    }

    Suena { target: area; tipo: "button" }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: boton.habilitado
        cursorShape: Qt.PointingHandCursor
        onEntered: if (boton.primario) pasar.restart()
        onClicked: { chispazo.restart(); boton.pulsado(); }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, boton, () => { if (boton.habilitado) boton.pulsado(); })
    Enfoque {}
}
