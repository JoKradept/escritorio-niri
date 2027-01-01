import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Campo de busqueda estilo osu!: texto a la izquierda y la lupa en su propio tramo.
Item {
    id: buscador

    property alias texto: entrada.text
    readonly property alias enfocado: entrada.activeFocus
    property string pista: "Escribe para buscar…"
    property string detalle: ""          // texto pequeno debajo ("14.050 resultados")
    property color tonoDetalle: "#ffcc22"
    property bool sombra: false
    property bool plano: false           // el recto de los ajustes (SettingsSearchTextBox)
    property bool conBorde: true         // orilla de color mientras se escribe
    property var antes: []               // quien ve las teclas antes que el campo
    signal aceptado(string texto)

    function enfocar() { entrada.forceActiveFocus(); }

    implicitWidth: 360
    implicitHeight: detalle === "" ? 42 : 54

    readonly property real letra: Tema.letraOsu(plano ? 17.5 : 20)
    readonly property int grosor: plano ? Font.Medium : Font.Bold
    Rectangle { visible: buscador.plano; anchors.fill: parent; radius: 5; color: Tema.panel.fondo }
    // La caja clara asoma a la derecha, donde va la lupa.
    Forma { visible: !buscador.plano; anchors.fill: parent; radius: 7; sombra: buscador.sombra; color: Tema.superficie }
    Forma {
        visible: !buscador.plano
        width: parent.width - 50
        height: parent.height
        radius: 7
        color: Tema.fondoMedio
        border.width: entrada.activeFocus && buscador.conBorde ? Tema.fichaBorde : 0
        border.color: Tema.acento
    }
    Item {
        id: tramoLupa
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: buscador.plano ? 40 : 50
        // Vacio: lupa (un clic enfoca). Con texto: ✕ que lo borra.
        readonly property bool conTexto: entrada.text !== ""
        Resorte { id: cambia; meta: tramoLupa.conTexto ? 1 : 0; respuesta: 0.28; freno: 0.6 }
        Resorte { id: toca; meta: zonaLupa.pressed ? 0.8 : zonaLupa.containsMouse ? 1.14 : 1; tipo: "vivo" }
        Icono {
            anchors.centerIn: parent
            text: "󰍉"
            tam: "grande"
            tono: Tema.texto
            // Se cambian girando: una se va mientras la otra llega.
            scale: Math.max(0, 1 - cambia.valor) * toca.valor
            rotation: 90 * cambia.valor
        }
        Icono {
            anchors.centerIn: parent
            text: "󰅖"
            tam: "grande"
            tono: zonaLupa.containsMouse ? Tema.peligro : Tema.texto
            scale: Math.max(0, cambia.valor) * toca.valor
            rotation: 90 * (cambia.valor - 1)
            Behavior on tono { Tinte {} }
        }
        Suena { target: zonaLupa }
        MouseArea {
            id: zonaLupa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { entrada.text = ""; entrada.forceActiveFocus(); }
        }
    }

    Teclas { target: entrada }
    TextInput {
        id: entrada
        activeFocusOnTab: true
        Keys.forwardTo: buscador.antes
        anchors.left: parent.left
        anchors.right: tramoLupa.left
        anchors.leftMargin: 11 - Tema.inclinacion * (buscador.detalle === "" ? 0 : 4)
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: buscador.detalle === "" ? 0 : -5
        color: Tema.texto
        selectionColor: Tema.alfa(Tema.acento, 0.4)
        font.family: Tema.fuente
        font.pixelSize: buscador.letra
        font.weight: buscador.grosor
        clip: true
        onAccepted: buscador.aceptado(text)

        Texto {
            visible: entrada.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: buscador.pista
            font.pixelSize: buscador.letra
            font.weight: buscador.grosor
            tono: buscador.plano ? Tema.panel.textoTenue : Tema.textoTenue
        }
    }
    Texto {
        visible: buscador.detalle !== ""
        anchors.left: entrada.left
        anchors.top: entrada.bottom
        anchors.topMargin: 0.5
        text: buscador.detalle
        font.pixelSize: Tema.letraOsu(12)
        font.weight: Font.Bold
        tono: buscador.tonoDetalle
    }
}
