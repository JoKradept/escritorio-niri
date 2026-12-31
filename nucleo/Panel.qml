import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Ventana de un modulo: velo oscuro y tarjeta inclinada (paralelogramo) con franja de
// encabezado. Cada pieza del contenido se recorre siguiendo la diagonal de la tarjeta.
PanelWindow {
    id: panel

    property var pantalla
    property string titulo: ""
    property string descripcion: ""
    property string icono: ""
    property color tono: Tema.acento
    property int ancho: 640
    default property alias contenido: cuerpo.data
    property alias accesorios: accesorios.data
    property bool saliendo: false       // lo pone Lanzador al cerrar
    signal cerrar
    signal aceptar

    screen: pantalla
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    // Al irse suelta el teclado y el raton de inmediato.
    WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: saliendo ? sinRaton : null
    Region { id: sinRaton }

    // 0 = fuera, 1 = en su lugar. Llega creciendo desde abajo; se va mas rapido.
    Resorte {
        id: presencia
        inicio: 0
        meta: panel.saliendo ? 0 : 1
        respuesta: panel.saliendo ? 0.2 : 0.36
        freno: panel.saliendo ? 1 : 0.68
    }
    WlrLayershell.namespace: "escritorio-" + titulo.toLowerCase()

    Rectangle {
        anchors.fill: parent
        color: Tema.velo
        opacity: Math.max(0, Math.min(1, presencia.valor))

        MouseArea {
            anchors.fill: parent
            onClicked: panel.cerrar()
        }
    }

    Item {
        id: tarjeta
        anchors.centerIn: parent
        // Pantallas chicas o angostas: se angosta hasta lo que quepa (el contenido se reacomoda), y
        // si aun asi no cabe de alto, se encoge entera.
        width: Math.min(panel.ancho, panel.width - 48 - k * height)
        height: columna.implicitHeight + 2 * margen
        readonly property real encaje: Math.min(1, (panel.height - 40) / Math.max(1, height))
        focus: true
        // Los controles que toman el foco (p. ej. Deslizador) se lo devuelven aqui al soltarse.
        readonly property bool raizFoco: true

        readonly property int margen: 24
        readonly property real k: Tema.inclinacion
        // Recorrido horizontal de un punto a la altura `y` de la tarjeta.
        function recorrido(y) { return -k * (y - height / 2); }

        scale: (0.93 + 0.07 * presencia.valor) * encaje
        anchors.verticalCenterOffset: 34 * (1 - presencia.valor)
        opacity: Math.max(0, Math.min(1, presencia.valor * 1.5))
        Component.onCompleted: forceActiveFocus()
        // Mientras se desvanece se dibuja como una sola capa: si no, lo que esta encimado
        // (p. ej. el encabezado detras del cuerpo de una columna) se transparenta.
        layer.enabled: opacity < 1
        layer.smooth: true

        Keys.onEscapePressed: panel.cerrar()
        Keys.onReturnPressed: panel.aceptar()
        Keys.onEnterPressed: panel.aceptar()

        Tarjeta {
            anchors.fill: parent

            // Que los clics dentro de la tarjeta no la cierren.
            MouseArea { anchors.fill: parent }
        }

        ColumnLayout {
            id: columna
            anchors.fill: parent
            anchors.margins: tarjeta.margen
            spacing: 18

            // Franja de encabezado: titulo, descripcion, accesorios y cerrar.
            Item {
                id: franja
                Layout.fillWidth: true
                implicitHeight: encabezado.implicitHeight + 24
                transform: Translate { x: tarjeta.recorrido(tarjeta.margen + franja.y + franja.height / 2) }

                Forma {
                    anchors.fill: parent
                    color: Tema.alfa(panel.tono, 0.22)
                    border.width: Tema.fichaBorde
                    border.color: Tema.alfa(panel.tono, 0.6)
                }

                RowLayout {
                    id: encabezado
                    anchors.fill: parent
                    anchors.leftMargin: 26
                    anchors.rightMargin: 16
                    spacing: 14

                    Icono {
                        text: panel.icono
                        tam: "titulo"
                        tono: panel.tono
                    }
                    // En pantallas angostas el titulo y la descripcion se cortan con «…» en vez de salirse.
                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true
                        Layout.maximumWidth: implicitWidth
                        Layout.minimumWidth: 80
                        Texto {
                            Layout.fillWidth: true
                            text: panel.titulo
                            tipo: "titulo"
                            elide: Text.ElideRight
                        }
                        Texto {
                            Layout.fillWidth: true
                            visible: panel.descripcion !== ""
                            text: panel.descripcion
                            tipo: "detalle"
                            tono: Tema.textoSuave
                            elide: Text.ElideRight
                        }
                    }
                    // Lo que agrega cada modulo (chips, botones). Ocupa el espacio libre.
                    RowLayout {
                        id: accesorios
                        Layout.fillWidth: true
                        spacing: 8
                        onChildrenChanged: Tema.heredarRadio(accesorios, () => Tema.radioForma, () => franja.height)
                        Component.onCompleted: Tema.heredarRadio(accesorios, () => Tema.radioForma, () => franja.height)
                    }
                    Boton {
                        icono: "󰅖"
                        radio: Tema.radioDentro(Tema.radioForma, (franja.height - height) / 2)
                        onPulsado: panel.cerrar()
                    }
                }
            }

            ColumnLayout {
                id: cuerpo
                Layout.fillWidth: true
                // La separacion va como margen de cada pieza: asi la que se esta yendo (`lugar`
                // de 1 a 0) cierra tambien la suya. La de la ultima se descuenta aqui.
                spacing: 0
                readonly property int separacion: 18
                Layout.bottomMargin: -separacion

                // Cada pieza del contenido se recorre segun su altura en la tarjeta.
                property var hechos: []
                function acomodar() {
                    for (const hijo of children) {
                        if (hechos.includes(hijo)) continue;
                        const t = Qt.createQmlObject("import QtQuick; Translate {}", hijo);
                        t.x = Qt.binding(() => (hijo.corrida ?? 0) + tarjeta.recorrido(tarjeta.margen + cuerpo.y + hijo.y + hijo.height / 2));
                        hijo.transform = [t];
                        hijo.Layout.bottomMargin = Qt.binding(() => cuerpo.separacion * (hijo.lugar ?? 1));
                        hechos.push(hijo);
                    }
                }
                onChildrenChanged: acomodar()
                Component.onCompleted: acomodar()
            }
        }

        // Un clic en cualquier parte de la tarjeta suelta el control seleccionado
        // (devuelve el foco a la tarjeta) y deja pasar el clic a lo que este debajo.
        MouseArea {
            anchors.fill: parent
            z: 1000
            onPressed: m => {
                if (!tarjeta.activeFocus) tarjeta.forceActiveFocus();
                m.accepted = false;
            }
        }
    }
}
