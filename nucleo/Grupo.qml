import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Grupo plegable como los paneles de ajustes dentro del juego en osu!: fondo oscuro
// translucido, titulo en mayusculas y ☰ a la derecha para plegar/desplegar.
// `inclinado`: paralelogramo como las tarjetas; el contenido se mete lo que sale la forma.
Item {
    id: grupo

    property string titulo: ""
    property bool abierto: true
    default property alias contenido: cuerpo.data
    property alias accesorios: accesorios.data     // en el encabezado, antes del ☰ (interruptor, boton...)
    property bool inclinado: false
    property color fondo: Tema.alfa(Tema.fondoGrupo, 0.96)   // sobre algo del mismo color: Tema.superficie
    property bool sombra: inclinado          // flotando sobre el escritorio (ventanitas de la barra)
    readonly property real sobra: inclinado ? Tema.inclinacion * height / 2 : 0

    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: encabezado.height + (cuerpo.implicitHeight + 14) * Math.max(0, pliegue.valor)
    // Recorta solo mientras se pliega o esta plegado (asi el globo de un deslizador puede salir).
    clip: !abierto || pliegue.running
    Resorte { id: pliegue; meta: grupo.abierto ? 1 : 0; tipo: "suave" }

    Forma {
        anchors.fill: parent
        anchors.leftMargin: grupo.sobra
        anchors.rightMargin: grupo.sobra
        inclinacion: grupo.inclinado ? Tema.inclinacion : 0
        sombra: grupo.sombra
        radius: Tema.radioForma
        color: grupo.fondo
    }

    Item {
        id: encabezado
        width: parent.width
        height: 40
        Texto {
            anchors.left: parent.left
            anchors.leftMargin: 14 + grupo.sobra * 1.6
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 14 - 44 - grupo.sobra * 2 - accesorios.width - 8
            text: grupo.titulo.toUpperCase()
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 11
            tipo: "opcion"
            font.pixelSize: 16
            font.weight: Font.Black
            tono: Tema.texto
        }
        Icono {
            anchors.right: parent.right
            anchors.rightMargin: 12 + grupo.sobra * 0.4
            anchors.verticalCenter: parent.verticalCenter
            text: "󰍜"
            tam: "grande"
            tono: zona.containsMouse ? Tema.texto : Tema.textoSuave
            rotation: gira.valor
            Resorte { id: gira; meta: grupo.abierto ? 0 : -90; tipo: "vivo" }
            Behavior on tono { Tinte {} }
        }
        Suena { target: zona; clic: false }
        MouseArea {
            id: zona
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { grupo.abierto = !grupo.abierto; Sonidos.toca(grupo.abierto ? "dropdown-open" : "dropdown-close"); }
        }
        RowLayout {
            id: accesorios
            anchors.right: parent.right
            anchors.rightMargin: 44 + grupo.sobra * 0.4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
        }
    }

    ColumnLayout {
        id: cuerpo
        x: 10 + grupo.sobra
        y: encabezado.height
        width: parent.width - 10 - 18 - grupo.sobra * 2
        spacing: 14
        opacity: Math.max(0, Math.min(1, pliegue.valor * 1.4 - 0.4))
        enabled: grupo.abierto
    }
}
