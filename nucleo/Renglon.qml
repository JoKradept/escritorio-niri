import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Renglon de un Cajon, con el fondo de los ajustes de osu! y el icono en su cuadro como en sus
// notificaciones. `elegida`: el cuadro toma color y sale la lucecita verde a la izquierda.
// Con `interruptor`, a la derecha lleva el de osu! (y no la lucecita).
//   Renglon { icono: "󰓃"; texto: "Bocinas"; detalle: "En uso"; elegida: true; onPulsada: ... }
Item {
    id: renglon

    property string icono: ""
    property string texto: ""
    property string detalle: ""
    property bool elegida: false
    property bool interruptor: false
    property bool pulsable: true
    property color tono: Tema.panel.acento
    property alias accesorios: accesorios.data
    signal pulsada

    readonly property real inclinacion: 0
    readonly property real radio: 5
    Layout.fillWidth: true
    implicitHeight: Math.max(44, letras.implicitHeight + 14)
    opacity: (enabled ? 1 : 0.45) * llegada.opacidad
    transform: Translate { x: llegada.corrida }

    // Entrada desde la derecha, una tras otra, solo al abrirse la ventanita.
    readonly property bool esOpcion: true
    Llegada { id: llegada }
    Component.onCompleted: {
        for (let p = parent; p; p = p.parent)
            if (p.recien !== undefined) { if (p.recien) llegada.entrar(llegada.lugarDe(renglon, "esOpcion")); break; }
    }
    onElegidaChanged: fondo.destello()

    // Lucecita (NotificationLight): 6 x 15, en el margen.
    Rectangle {
        visible: !renglon.interruptor
        x: -11
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 15 * luz.valor
        radius: 3
        color: Tema.exito
        Resorte { id: luz; meta: renglon.elegida ? 1 : 0; tipo: "vivo" }
    }
    FondoRenglon { id: fondo; anchors.fill: parent; encima: area.containsMouse && renglon.pulsable }
    Rectangle {
        id: cuadro
        visible: renglon.icono !== ""
        x: 2; y: 2
        width: 38
        height: parent.height - 4
        topLeftRadius: 4
        bottomLeftRadius: 4
        color: renglon.elegida ? renglon.tono : Tema.panel.fondo
        Behavior on color { Tinte {} }
        Icono {
            anchors.centerIn: parent
            text: renglon.icono
            tono: renglon.elegida ? Tema.sobre(renglon.tono) : Tema.panel.contenido
            Behavior on tono { Tinte {} }
        }
    }
    Suena { target: area; clic: renglon.pulsable }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: renglon.pulsable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (renglon.pulsable) renglon.pulsada()
    }
    ColumnLayout {
        id: letras
        anchors.left: cuadro.visible ? cuadro.right : parent.left
        anchors.leftMargin: 10
        anchors.right: derecha.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        Letra {
            Layout.fillWidth: true
            text: renglon.texto
            osu: 15
            peso: Font.DemiBold
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.95
        }
        Letra {
            Layout.fillWidth: true
            visible: text !== ""
            text: renglon.detalle
            osu: 13
            peso: Font.Medium
            tono: Tema.panel.textoSuave
            elide: Text.ElideRight
        }
    }
    Row {
        id: derecha
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Row { id: accesorios; spacing: 2; anchors.verticalCenter: parent.verticalCenter }
        // El interruptor de osu!: 45 x 16; apagado, angosto y solo la orilla.
        Item {
            visible: renglon.interruptor
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? 45 : 0
            height: 16
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * (0.75 + 0.25 * abre.valor)
                height: 16
                radius: 8
                readonly property color orilla: area.containsMouse ? Tema.panel.acento : renglon.elegida ? Qt.darker(Tema.panel.acento, 1.1) : Tema.panel.orilla
                color: renglon.elegida ? orilla : Tema.alfa(orilla, 0)
                border.width: 3.2
                border.color: orilla
                Behavior on color { Tinte {} }
                Behavior on border.color { Tinte {} }
                Resorte { id: abre; meta: renglon.elegida ? 1 : 0; tipo: "vivo" }
            }
        }
    }

    activeFocusOnTab: renglon.pulsable && renglon.enabled
    Keys.onPressed: e => Tema.tecla(e, renglon, () => { if (renglon.pulsable) renglon.pulsada(); })
    Enfoque {}
}
