import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Pregunta al centro de la pantalla, como los dialogos de osu!: triangulos de fondo, icono en un
// anillo, titulo, explicacion, lo que se le ponga adentro y dos botones anchos.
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
    property color tono: "#cc3378"
    property bool listo: true           // false: el boton de aceptar no responde
    property int ancho: 460
    property bool saliendo: false
    default property alias contenido: cuerpo.data
    signal aceptar
    signal cancelar

    Component.onCompleted: Sonidos.toca("dialog-pop-in")
    onSaliendoChanged: if (saliendo) Sonidos.toca("dialog-pop-out")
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

    Resorte {
        id: entra
        inicio: 0
        meta: dialogo.saliendo ? 0 : 1
        respuesta: dialogo.saliendo ? 0.18 : 0.32
        freno: dialogo.saliendo ? 1 : 0.7
    }
    Resorte { id: golpe; meta: 0; respuesta: 0.16; freno: 0.28 }

    Rectangle {
        anchors.fill: parent
        color: Tema.velar(0.6, "permisos.sombra")
        opacity: Math.max(0, Math.min(1, entra.valor))
        MouseArea { anchors.fill: parent; hoverEnabled: true }
    }

    Rectangle {
        id: tarjeta
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: golpe.valor
        // Pantallas chicas: se angosta lo que haga falta y, si no cabe de alto, se encoge.
        width: Math.min(dialogo.ancho, dialogo.width - 40)
        height: columna.implicitHeight + 48
        readonly property real encaje: Math.min(1, (dialogo.height - 40) / Math.max(1, height))
        radius: Tema.radio
        color: Tema.fondoGrupo
        opacity: Math.max(0, Math.min(1, entra.valor * 1.5))
        scale: (0.82 + 0.18 * entra.valor) * encaje
        focus: true
        Keys.onEscapePressed: dialogo.cancelar()
        Keys.onReturnPressed: if (dialogo.listo) dialogo.aceptar()
        Keys.onEnterPressed: if (dialogo.listo) dialogo.aceptar()

        Triangulos {
            anchors.fill: parent
            radio: parent.radius
            semilla: dialogo.titulo
            cantidad: 11
            tono: Tema.alfa(Qt.lighter(Tema.fondoGrupo, 1.7), 0.5)
            mover: true
        }

        ColumnLayout {
            id: columna
            x: 28
            y: 24
            width: parent.width - 56
            spacing: 10

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 72
                implicitHeight: 72
                radius: 36
                color: Tema.alfa(dialogo.tono, 0.22)
                border.width: 4
                border.color: Qt.lighter(dialogo.tono, 1.2)
                Icono { anchors.centerIn: parent; text: dialogo.icono; tam: "enorme"; tono: "#ffffff" }
            }
            Texto {
                Layout.fillWidth: true
                Layout.topMargin: 4
                horizontalAlignment: Text.AlignHCenter
                text: dialogo.titulo
                tipo: "titulo"
                font.weight: Font.Bold
                wrapMode: Text.Wrap
                elide: Text.ElideNone
            }
            Texto {
                visible: text !== ""
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: dialogo.texto
                tono: Tema.textoSuave
                wrapMode: Text.Wrap
                maximumLineCount: 6
            }
            Texto {
                visible: text !== ""
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: dialogo.detalle
                tipo: "detalle"
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 3
            }
            ColumnLayout {
                id: cuerpo
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 10
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 8
                spacing: 12
                BotonAncho { Layout.preferredWidth: 1; implicitHeight: 46; texto: dialogo.no; sonido: "dialog-cancel"; tono: Tema.girar("#4a4560"); onPulsado: dialogo.cancelar() }
                BotonAncho { Layout.preferredWidth: 1; implicitHeight: 46; texto: dialogo.si; sonido: "dialog-ok"; tono: dialogo.tono; habilitado: dialogo.listo; onPulsado: dialogo.aceptar() }
            }
        }
    }
}
