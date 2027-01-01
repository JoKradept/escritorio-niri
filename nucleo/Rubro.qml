import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Seccion de un Cajon: la pastilla, el titulo y, a la derecha, acciones de texto ("VER TODOS").
//   Con `interruptor` es algo que se prende (WiFi, Bluetooth, sonido): todo el encabezado es el boton; prendido se
//   despliega y apagado se recoge. El clic emite `alternado`; con `confirmar`, el primero solo hace la `pregunta`.
//   Sin el, el encabezado muestra u oculta, y se recuerda (Plegados). Con `recogido` empieza plegado.
// Uno dentro de otro lleva `anidado: true`. Con `mostrar`, aparece y se va (Aparece).
//   Rubro { titulo: "Salida"; cuenta: 2; acciones: [{ texto: "Buscar", hacer: () => ... }]   Renglon {} }
Aparece {
    id: rubro

    property string titulo: ""
    property bool anidado: false
    property bool recogido: false           // asi empieza; se recuerda si el usuario lo cambio
    property bool plegable: true
    property string clave: (recogido ? "+" : "") + titulo      // con que nombre se recuerda
    property int cuenta: -1                 // -1: sin numero
    property var acciones: []
    property string ayuda: ""               // explicacion: un icono que la dice al pasar el raton

    property bool interruptor: false
    property bool prendido: false
    property bool ocupado: false            // cambiando: no recibe clics
    property bool confirmar: false
    property string pregunta: "¿Seguro?"
    property string falla: ""               // por que no se pudo: un icono que lo dice al pasar el raton
    property bool seguro: false             // esperando el segundo clic
    signal alternado

    default property alias contenido: cuerpo.data

    readonly property Colores tinta: Tema.coloresDe(rubro)
    readonly property bool abierto: interruptor ? prendido : !plegable || Plegados.cuales.includes(clave) === recogido
    function tocar() {
        if (!interruptor) { Plegados.alternar(clave); Sonidos.toca(abierto ? "dropdown-open" : "dropdown-close"); return; }
        if (ocupado) return;
        if (confirmar && !seguro) { seguro = true; duda.restart(); Sonidos.clic(); return; }
        seguro = false;
        Sonidos.interruptor(!prendido);
        alternado();
    }
    // Lo que se iba a cortar ya se fue: la pregunta no aplica.
    onConfirmarChanged: if (!confirmar) seguro = false
    Timer { id: duda; interval: 4000; onTriggered: rubro.seguro = false }

    Item {
        Layout.fillWidth: true
        Layout.leftMargin: rubro.anidado ? 12 : 0
        implicitHeight: cabeza.height + cuna.height
        opacity: rubro.enabled ? 1 : 0.45
        Item {
            id: cabeza
            readonly property real inclinacion: 0
            readonly property bool suena: true      // tocar() ya pone el sonido (ver Tema.tecla)
            readonly property bool sirve: rubro.interruptor || rubro.plegable
            width: parent.width
            height: 30
            activeFocusOnTab: sirve && rubro.enabled
            Keys.onPressed: e => Tema.tecla(e, cabeza, () => rubro.tocar())
            Enfoque {}

            Rectangle {
                id: pastilla
                readonly property color vivo: area.containsMouse ? "#8c66ff" : "#7f5de8"
                anchors.verticalCenter: parent.verticalCenter
                width: rubro.anidado ? 9 : 11
                height: rubro.anidado ? 18 : 22
                radius: width / 2
                color: Tema.alfa(vivo, rubro.abierto ? 1 : 0)
                border.width: rubro.anidado ? 2 : 3
                border.color: rubro.abierto || area.containsMouse ? vivo : Qt.darker(vivo, 1.3)
                opacity: rubro.ocupado ? 0.5 : 1
                Behavior on color { Tinte {} }
                Behavior on border.color { Tinte {} }
            }
            Letra {
                id: letrero
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, derecha.x - x - 10 - (numero.visible ? numero.width + 6 : 0))
                text: rubro.titulo
                osu: rubro.anidado ? 15 : 17
                peso: Font.Bold
                elide: Text.ElideRight
                tono: rubro.abierto ? "#ffffff" : area.containsMouse ? "#d6cff0" : "#c2b8e0"
            }
            Letra { id: numero; anchors.left: letrero.right; anchors.leftMargin: 6; anchors.verticalCenter: parent.verticalCenter; visible: rubro.cuenta >= 0; text: rubro.cuenta; osu: rubro.anidado ? 14 : 16; peso: Font.Bold; tono: "#ffcc22" }
            Suena { target: area; clic: false }

            Row {
                id: derecha
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14
                // La pregunta toma el lugar de las acciones.
                Letra {
                    visible: text !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: rubro.seguro ? rubro.pregunta : rubro.ocupado ? "Cambiando…" : ""
                    osu: 14
                    peso: Font.DemiBold
                    tono: rubro.seguro ? "#ffcc22" : rubro.tinta.textoSuave
                }
                Icono {
                    visible: rubro.falla !== "" && !rubro.seguro && !rubro.ocupado
                    z: 1
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰀦"
                    tam: "chico"
                    tono: "#ffcc22"
                    HoverHandler { id: porque; margin: 6 }
                    Globo { visible: porque.hovered; texto: rubro.falla }
                }
                Icono {
                    visible: rubro.ayuda !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰋽"
                    tam: "chico"
                    tono: queEs.hovered ? Tema.texto : rubro.tinta.textoSuave
                    HoverHandler { id: queEs; margin: 6 }
                    Globo { visible: queEs.hovered; texto: rubro.ayuda }
                }
                Repeater {
                    model: rubro.seguro || rubro.ocupado || !rubro.abierto ? [] : rubro.acciones
                    Letra {
                        id: accion
                        required property var modelData
                        readonly property real inclinacion: 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.texto.toUpperCase()
                        osu: 14
                        peso: Font.DemiBold
                        tono: zona.containsMouse || activeFocus ? Tema.texto : rubro.tinta.textoSuave
                        Behavior on color { Tinte {} }
                        Suena { target: zona }
                        MouseArea {
                            id: zona
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: accion.modelData.hacer()
                        }
                        activeFocusOnTab: true
                        Keys.onPressed: e => Tema.tecla(e, accion, () => accion.modelData.hacer())
                        Enfoque {}
                    }
                }
                Interruptor {
                    visible: rubro.interruptor
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 45
                    activo: rubro.prendido
                    encima: area.containsMouse
                    enabled: false          // el clic es de todo el encabezado
                }
            }
            MouseArea {
                id: area
                z: -1
                anchors.fill: parent
                anchors.leftMargin: -8
                enabled: cabeza.sirve
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rubro.tocar()
            }
        }
        // Solo se recorta mientras se mueve, y por los lados no: ahi van la lucecita y el marco del teclado.
        Item {
            id: cuna
            x: -16
            y: cabeza.height
            width: parent.width + 32
            height: (cuerpo.implicitHeight > 0 ? cuerpo.implicitHeight + 8 : 0) * Math.max(0, abre.valor)
            visible: abre.valor > 0.004
            enabled: rubro.abierto
            clip: abre.valor < 0.999
            opacity: Math.min(1, abre.valor * 1.3)
            Resorte { id: abre; meta: rubro.abierto ? 1 : 0; dura: 300 }
            ColumnLayout {
                id: cuerpo
                x: 16
                y: 4
                width: parent.width - 32
                spacing: 4
            }
        }
    }
}
