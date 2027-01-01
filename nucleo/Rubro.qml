import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Seccion de un Cajon. La pastilla y el titulo son un solo boton: llena y desplegada, o hueca y recogida.
//   Con `interruptor` la pastilla es el estado de verdad (WiFi, Bluetooth, sonido...): prendido se despliega y
//   apagado se recoge; el clic emite `alternado`. Con `confirmar`, el primer clic solo hace la `pregunta`.
//   Sin el, nada mas muestra u oculta, y se recuerda (Plegados).
// Un Rubro dentro de otro lleva `anidado: true`: se va con el de arriba.
// A la derecha, acciones de puro texto ("BORRAR"); recogida solo quedan las `siempre`.
//   Rubro { titulo: "Salida"; cuenta: 2; acciones: [{ texto: "Buscar", hacer: () => ... }]   Renglon {} }
Item {
    id: rubro

    property string titulo: ""
    property bool recogido: false           // asi empieza; se recuerda si el usuario lo cambio
    property string clave: (recogido ? "+" : "") + titulo      // con que nombre se recuerda
    property bool plegable: true
    property bool anidado: false

    property bool interruptor: false
    property bool prendido: false
    property bool ocupado: false            // cambiando: no recibe clics
    // Lo que hace el clic (sale a la derecha con el raton encima): prendido, apagado; y como se llama apagado.
    property var verbos: ["Apagar", "Encender", "Apagado"]
    property bool confirmar: false
    property string pregunta: "¿Seguro?"
    property bool seguro: false             // esperando el segundo clic
    property string falla: ""               // por que no se pudo: un icono que lo dice al pasar el raton
    property string ayuda: ""               // explicacion: un icono junto a las acciones que la dice al pasar el raton
    signal alternado

    readonly property bool abierto: interruptor ? prendido : !plegable || Plegados.cuales.includes(clave) === recogido
    function tocar() {
        if (!interruptor) { if (plegable) { Plegados.alternar(clave); Sonidos.toca(abierto ? "dropdown-open" : "dropdown-close"); } return; }
        if (ocupado) return;
        if (confirmar && !seguro) { seguro = true; duda.restart(); Sonidos.clic(); return; }
        seguro = false;
        Sonidos.interruptor(!prendido);
        alternado();
    }
    onAbiertoChanged: brinca.brincar()
    Timer { id: duda; interval: 4000; onTriggered: rubro.seguro = false }

    property int cuenta: -1                 // -1: sin numero
    property var acciones: []
    property real lugar: 1                  // 1..0: se va y las de abajo cierran su hueco
    default property alias contenido: cuerpo.data
    readonly property int izquierda: anidado ? 12 : 20
    readonly property int derecha: anidado ? 0 : 20

    Layout.fillWidth: true
    implicitHeight: (cabeza.y + cabeza.height + 6 + cuna.height) * Math.max(0, Math.min(1, lugar))
    opacity: Math.max(0, Math.min(1, lugar * 1.5))

    Item {
        id: cabeza
        x: rubro.izquierda
        y: 6
        width: parent.width - rubro.izquierda - rubro.derecha
        height: 26

        Item {
            id: mando
            readonly property real inclinacion: 0
            readonly property bool sirve: rubro.interruptor || rubro.plegable
            readonly property bool suena: true      // tocar() ya pone el sonido (ver Tema.tecla)
            width: letrero.x + letrero.width + (numero.visible ? numero.width + 6 : 0)
            height: parent.height
            activeFocusOnTab: sirve
            Keys.onPressed: e => Tema.tecla(e, mando, () => rubro.tocar())
            Enfoque {}

            Rectangle {
                id: pastilla
                visible: mando.sirve
                readonly property color vivo: area.containsMouse ? Tema.girar("#8c66ff") : Tema.girar("#7f5de8")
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
                Apriete { id: brinca; objetivo: pastilla; presionado: area.pressed; minimo: 0.8 }
            }
            Letra {
                id: letrero
                x: pastilla.visible ? 20 : 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, cabeza.width - x - Math.max(botones.width, rubro.interruptor ? 90 : 0) - numero.width - 20)
                text: rubro.titulo.toUpperCase()
                osu: rubro.anidado ? 14 : 16
                peso: Font.Black
                tono: rubro.abierto ? "#ffffff" : area.containsMouse ? Tema.girar("#d6cff0") : Tema.girar("#c2b8e0")
                Behavior on tono { Tinte {} }
            }
            Letra { id: numero; x: letrero.x + letrero.width + 6; anchors.verticalCenter: parent.verticalCenter; visible: rubro.cuenta >= 0; text: rubro.cuenta; osu: rubro.anidado ? 14 : 16; peso: Font.Black; tono: "#ffcc22" }
            Suena { target: area; clic: false }
            MouseArea {
                id: area
                anchors.fill: parent
                anchors.leftMargin: -8
                enabled: mando.sirve
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rubro.tocar()
            }
        }
        // Apagada, cambiando, preguntando o lo que hara el clic. Toma el lugar de las acciones en vez de ponerse a
        // su lado: si cambiara el ancho del titulo, el cursor quedaria fuera de el y esto parpadearia.
        Letra {
            id: estado
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, cabeza.width - mando.width - 8)
            text: !rubro.interruptor ? "" : rubro.seguro ? rubro.pregunta : rubro.ocupado ? "Cambiando…"
                : area.containsMouse ? rubro.verbos[rubro.prendido ? 0 : 1]
                : rubro.prendido || rubro.falla !== "" || rubro.acciones.some(a => a.siempre) ? "" : rubro.verbos[2]
            osu: 14
            peso: Font.Medium
            tono: rubro.seguro ? "#ffcc22" : area.containsMouse && !rubro.ocupado ? Tema.textoSuave : Tema.textoTenue
        }
        Row {
            id: botones
            opacity: estado.text === "" ? 1 : 0     // no `visible`: su ancho no debe cambiar
            enabled: opacity === 1
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            Icono {
                visible: rubro.falla !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: "󰀦"
                tam: "chico"
                tono: Tema.peligro
                MouseArea { id: porque; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true }
                Globo { visible: porque.containsMouse; texto: rubro.falla }
            }
            Icono {
                visible: rubro.ayuda !== "" && rubro.abierto
                anchors.verticalCenter: parent.verticalCenter
                text: "󰋽"
                tam: "chico"
                tono: queEs.containsMouse ? Tema.texto : Tema.textoSuave
                MouseArea { id: queEs; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true }
                Globo { visible: queEs.containsMouse; texto: rubro.ayuda }
            }
            Repeater {
                model: rubro.abierto ? rubro.acciones : rubro.acciones.filter(a => a.siempre)
                Letra {
                    id: accion
                    required property var modelData
                    readonly property real inclinacion: 0
                    text: modelData.texto.toUpperCase()
                    osu: 16
                    peso: Font.Medium
                    tono: modelData.activa ? "#ffcc22" : zona.containsMouse || activeFocus ? Tema.texto : Tema.textoSuave
                    Behavior on color { Tinte {} }
                    Suena { target: zona }
                    MouseArea {
                        id: zona
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: accion.modelData.hacer()
                    }
                    activeFocusOnTab: true
                    Keys.onPressed: e => Tema.tecla(e, accion, () => accion.modelData.hacer())
                    Enfoque {}
                }
            }
        }
    }
    // Solo se recorta mientras se mueve: desplegada, el marco del teclado se sale de su orilla.
    Item {
        id: cuna
        y: cabeza.y + cabeza.height + 6
        width: parent.width
        height: (cuerpo.implicitHeight + 12) * Math.max(0, abre.valor)
        visible: abre.valor > 0.004
        enabled: rubro.abierto
        clip: abre.valor < 0.999
        opacity: Math.min(1, abre.valor * 1.3)
        Resorte { id: abre; meta: rubro.abierto ? 1 : 0; respuesta: 0.3; freno: 1 }
        ColumnLayout {
            id: cuerpo
            x: rubro.izquierda
            width: parent.width - rubro.izquierda - rubro.derecha
            spacing: 4
        }
    }
}
