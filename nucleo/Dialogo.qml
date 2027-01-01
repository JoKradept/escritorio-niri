import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Pregunta al centro de la pantalla (PopupDialog de osu!): triangulos de fondo, icono en un anillo, titulo,
// explicacion, lo que se le ponga adentro y los dos botones, uno sobre otro.
// Enter acepta y Esc cancela. Un clic afuera no hace nada: no se cierra sin querer.
PanelWindow {
    id: dialogo

    property var pantalla
    property string icono: "󰌾"
    property string titulo: ""
    property string texto: ""
    property string detalle: ""
    property string si: "Aceptar"
    property string no: "Cancelar"
    property bool listo: true           // false: el boton de aceptar no responde
    property int ancho: 500
    property bool saliendo: false       // se va en 500 ms: quien lo cierra espera eso
    default property alias contenido: cuerpo.data
    signal aceptar
    signal cancelar

    Component.onCompleted: { entra.start(); Sonidos.toca("dialog-pop-in"); }
    onSaliendoChanged: if (saliendo) { entra.stop(); sale.restart(); Sonidos.toca("dialog-pop-out"); } else { sale.stop(); entra.restart(); }
    function sacudir() { golpe.empujar(1400); }

    screen: pantalla
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-permisos"
    WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: saliendo ? sinRaton : null
    Region { id: sinRaton }

    // ENTER_DURATION y EXIT_DURATION de osu!: 500.
    property real ve: 0
    property real talla: 0.7
    property real aro: 20
    property real dibujo: 0
    ParallelAnimation {
        id: entra
        NumberAnimation { target: dialogo; property: "ve"; to: 1; duration: Movimiento.ms(500); easing.type: Easing.OutQuint }
        NumberAnimation { target: dialogo; property: "talla"; to: 1; duration: Movimiento.ms(750); easing.type: Easing.OutElastic; easing.period: 0.6 }
        NumberAnimation { target: dialogo; property: "aro"; to: 100; duration: Movimiento.ms(750); easing.type: Easing.OutQuint }
        SequentialAnimation {
            PauseAnimation { duration: Movimiento.ms(100) }
            NumberAnimation { target: dialogo; property: "dibujo"; to: 1; duration: Movimiento.ms(750); easing.type: Easing.OutQuint }
        }
    }
    ParallelAnimation {
        id: sale
        NumberAnimation { target: dialogo; property: "ve"; to: 0; duration: Movimiento.ms(500); easing.type: Easing.OutQuint }
        NumberAnimation { target: dialogo; property: "talla"; to: 0.7; duration: Movimiento.ms(500); easing.type: Easing.OutQuad }
    }
    Resorte { id: golpe; meta: 0; fisico: true; respuesta: 0.16; freno: 0.28 }

    Rectangle {
        anchors.fill: parent
        color: Tema.velar(0.5, "permisos.sombra")
        opacity: dialogo.ve
        MouseArea { anchors.fill: parent; hoverEnabled: true }
    }

    Rectangle {
        id: tarjeta
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: golpe.valor
        // Pantallas chicas: se angosta lo que haga falta y, si no cabe de alto, se encoge.
        width: Math.min(dialogo.ancho, dialogo.width - 40)
        height: columna.implicitHeight + 90
        readonly property real encaje: Math.min(1, (dialogo.height - 40) / Math.max(1, height))
        radius: 20
        color: "#221a21"
        opacity: dialogo.ve
        scale: dialogo.talla * encaje
        focus: true
        Keys.onEscapePressed: dialogo.cancelar()
        Keys.onReturnPressed: if (dialogo.listo) dialogo.aceptar()
        Keys.onEnterPressed: if (dialogo.listo) dialogo.aceptar()

        Sombra { z: -1; anchors.fill: parent; radio: 20; difuso: 14; tono: Qt.rgba(0, 0, 0, 0.2) }
        Triangulos {
            anchors.fill: parent
            radio: parent.radius
            semilla: dialogo.titulo
            cantidad: 11
            tono: Tema.alfa("#6a4a66", 0.09)
            mover: true
        }

        ColumnLayout {
            id: columna
            y: 60
            width: parent.width
            spacing: 10

            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 100
                implicitHeight: 100
                Rectangle {
                    x: 50 - width / 2
                    y: 35 - height / 2
                    width: dialogo.aro
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 5
                    border.color: "#ffffff"
                }
                Icono { x: 50 - width / 2; y: 33 - height / 2; text: dialogo.icono; font.pixelSize: 70; scale: dialogo.dibujo; tono: "#ffffff" }
            }
            Letra {
                Layout.fillWidth: true
                Layout.leftMargin: 15
                Layout.rightMargin: 15
                Layout.bottomMargin: 8
                horizontalAlignment: Text.AlignHCenter
                text: dialogo.titulo
                osu: 25
                peso: Font.Medium
                wrapMode: Text.Wrap
                elide: Text.ElideNone
            }
            Letra {
                visible: text !== ""
                Layout.fillWidth: true
                Layout.leftMargin: 15
                Layout.rightMargin: 15
                horizontalAlignment: Text.AlignHCenter
                text: dialogo.texto
                osu: 18
                peso: Font.Medium
                wrapMode: Text.Wrap
                maximumLineCount: 6
            }
            Letra {
                visible: text !== ""
                Layout.fillWidth: true
                Layout.leftMargin: 15
                Layout.rightMargin: 15
                horizontalAlignment: Text.AlignHCenter
                text: dialogo.detalle
                osu: 14
                peso: Font.Medium
                tono: "#b3a6b1"
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 3
            }
            ColumnLayout {
                id: cuerpo
                visible: children.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: 50       // al ancho de los botones
                Layout.rightMargin: 50
                spacing: 10
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 38
                spacing: 5
                BotonDialogo { texto: dialogo.si; sonido: "dialog-ok"; habilitado: dialogo.listo; onPulsado: dialogo.aceptar() }
                BotonDialogo { texto: dialogo.no; sonido: "dialog-cancel"; tono: "#66ccff"; onPulsado: dialogo.cancelar() }
            }
        }
    }
}
