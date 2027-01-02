import QtQuick
import qs.nucleo

// Reloj de la barra de arriba, como el completo de osu! (ToolbarClock.cs), sin manecillas: la hora y, debajo y en chico, la fecha.
Item {
    id: reloj

    property bool conFecha: true
    property bool segundos: true
    property bool doceHoras: true
    property color tono: "#ff99cc"                          // la linea chica
    property bool conRotulo: false                          // la fecha larga sale como los rotulos de la barra
    property bool activo: false                             // lo suyo esta abierto
    property string detalle: ""                             // debajo de la fecha larga, en el rotulo
    signal pulsado
    signal otroClic(string cual)                            // "derecho" | "rueda"

    property date ahora: new Date()
    readonly property string hora: {
        const h = ahora.getHours(), dos = n => String(n).padStart(2, "0");
        return (doceHoras ? (h % 12 || 12) : dos(h)) + ":" + dos(ahora.getMinutes())
             + (segundos ? ":" + dos(ahora.getSeconds()) : "")
             + (doceHoras ? (h < 12 ? " a.m." : " p.m.") : "");
    }
    // "mar 29 dic"; solo cambia al pasar la medianoche.
    readonly property string fecha: ahora.toLocaleDateString(Qt.locale("es_MX"), "ddd d MMM").replace(/\./g, "")

    implicitWidth: letras.x + letras.width + 13
    implicitHeight: 40

    // Cada disparo se alinea con el cambio de segundo (o de minuto, si no salen), para que no se atrase ni se salte uno.
    function falta() { const d = new Date(); return (segundos ? 1000 : 60000 - d.getSeconds() * 1000) - d.getMilliseconds() + 5; }
    Timer {
        id: pulso
        running: reloj.visible && (reloj.Window.window?.visible ?? false)     // con la barra escondida, nada
        interval: reloj.falta()
        onTriggered: { reloj.ahora = new Date(); interval = reloj.falta(); restart(); }
        onRunningChanged: if (running) { reloj.ahora = new Date(); interval = reloj.falta(); }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: 6
        color: reloj.activo ? "#cd1d47" : Qt.rgba(1, 1, 1, 0.24)
        opacity: reloj.activo || area.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(200) } }
    }
    Item {
        id: letras
        readonly property bool dos: chica.text !== ""
        x: 13
        width: Math.max(grande.implicitWidth, chica.implicitWidth)
        height: parent.height
        // Cada cifra mide lo mismo: que al cambiar el segundo no se mueva lo de al lado.
        TextMetrics { id: cero; text: "0"; font.family: chica.font.family; font.pixelSize: Tema.letraOsu(16); font.weight: Font.Medium }
        Row {
            id: grande
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: letras.dos ? -3.5 : 0
            Repeater {
                model: reloj.hora.length
                Letra {
                    required property int index
                    text: reloj.hora[index] ?? ""
                    width: /\d/.test(text) ? cero.advanceWidth - 0.4 : implicitWidth
                    horizontalAlignment: Text.AlignHCenter
                    osu: 16
                    peso: Font.Medium
                    tono: "#ffffff"
                }
            }
        }
        Letra {
            id: chica
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 7.5
            text: reloj.conFecha ? reloj.fecha : ""
            osu: 10
            peso: Font.Bold
            tono: reloj.tono
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; onClicked: e => { if (e.button === Qt.LeftButton) reloj.pulsado(); else reloj.otroClic(e.button === Qt.RightButton ? "derecho" : "rueda"); } }
    readonly property string larga: ahora.toLocaleDateString(Qt.locale("es_MX"), "dddd d 'de' MMMM 'de' yyyy")
    Globo { visible: area.containsMouse && !reloj.conRotulo; texto: reloj.larga }
    RotuloArriba { mostrar: area.containsMouse && reloj.conRotulo; titulo: reloj.larga; detalle: reloj.detalle }
}
