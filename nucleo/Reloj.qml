import QtQuick
import qs.nucleo

// Reloj de la barra de arriba, como el digital de osu!: la hora y, debajo y en chico, la fecha.
// `extra` va junto a la fecha (la barra pone ahi la bateria cuando no esta enchufada).
Item {
    id: reloj

    property bool conFecha: true
    property string extra: ""
    property bool segundos: true
    property bool doceHoras: true
    property color tono: Tema.rosa                          // la linea chica
    property bool conRotulo: false                          // la fecha larga sale como los rotulos de la barra
    signal pulsado

    property date ahora: new Date()
    readonly property string hora: {
        const h = ahora.getHours(), dos = n => String(n).padStart(2, "0");
        return (doceHoras ? (h % 12 || 12) : dos(h)) + ":" + dos(ahora.getMinutes())
             + (segundos ? ":" + dos(ahora.getSeconds()) : "")
             + (doceHoras ? (h < 12 ? " a.m." : " p.m.") : "");
    }
    // "mar 29 dic"; solo cambia al pasar la medianoche.
    readonly property string fecha: ahora.toLocaleDateString(Qt.locale("es_MX"), "ddd d MMM").replace(/\./g, "")

    implicitWidth: letras.width + 16
    implicitHeight: 44

    // Cada disparo se alinea con el cambio de segundo, para que no se atrase ni se salte uno.
    Timer {
        id: pulso
        running: reloj.visible && (reloj.Window.window?.visible ?? false)     // con la barra escondida, nada
        interval: 1000 - new Date().getMilliseconds() + 5
        onTriggered: { reloj.ahora = new Date(); interval = 1000 - reloj.ahora.getMilliseconds() + 5; restart(); }
        onRunningChanged: if (running) reloj.ahora = new Date()
    }

    Rectangle {
        anchors.fill: parent
        radius: Tema.radioForma
        color: Tema.alfa(Tema.texto, area.containsMouse ? 0.1 : 0)
        Behavior on color { Tinte {} }
    }
    Column {
        id: letras
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        Contador { texto: reloj.hora; tipo: "subtitulo" }
        Texto {
            visible: text !== ""
            text: [reloj.conFecha ? reloj.fecha : "", reloj.extra].filter(x => x !== "").join("  ·  ")
            tipo: "mini"
            tono: reloj.tono
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: reloj.pulsado() }
    readonly property string larga: ahora.toLocaleDateString(Qt.locale("es_MX"), "dddd d 'de' MMMM 'de' yyyy")
    Globo { visible: area.containsMouse && !reloj.conRotulo; texto: reloj.larga }
    RotuloArriba { mostrar: area.containsMouse && reloj.conRotulo; titulo: reloj.larga }
}
