import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Algo que se prende y se apaga, en grande: toda la baldosa es el boton y toma color si esta prendida.
//   Con `confirmar`, el primer clic solo hace la `pregunta` (se pone amarilla) y el segundo la cumple.
//   Cuadricula { Baldosa { icono: "󰖩"; titulo: "WiFi"; detalle: "MiRed"; prendido: true; onAlternado: ... } }
Item {
    id: baldosa

    property string icono: ""
    property string titulo: ""
    property string detalle: prendido ? "Encendido" : "Apagado"
    property bool prendido: false
    property bool ocupado: false            // cambiando: no recibe clics
    property bool confirmar: false
    property string pregunta: "¿Seguro?"
    property string falla: ""               // por que no se pudo: completa, al pasar el raton
    property string ayuda: ""
    property color tono: "#6b3df5"
    property bool seguro: false             // esperando el segundo clic
    signal alternado

    function tocar() {
        if (ocupado) return;
        if (confirmar && !seguro) { seguro = true; duda.restart(); Sonidos.clic(); return; }
        seguro = false;
        Sonidos.interruptor(!prendido);
        alternado();
    }
    // Lo que se iba a cortar ya se fue: la pregunta no aplica.
    onConfirmarChanged: if (!confirmar) seguro = false
    Timer { id: duda; interval: 4000; onTriggered: baldosa.seguro = false }

    readonly property real inclinacion: 0
    readonly property real radio: 7
    readonly property bool suena: true      // tocar() ya pone el sonido (ver Tema.tecla)
    readonly property color letra: seguro ? Tema.textoSobreColor : "#ffffff"
    Layout.fillWidth: true
    width: parent?.celda ?? implicitWidth  // en una Cuadricula
    implicitHeight: 54
    opacity: (enabled ? 1 : 0.4) * llegada.opacidad
    transform: Translate { x: llegada.corrida }

    readonly property bool esOpcion: true
    Llegada { id: llegada }
    Component.onCompleted: {
        for (let p = parent; p; p = p.parent)
            if (p.recien !== undefined) { if (p.recien) llegada.entrar(llegada.lugarDe(baldosa, "esOpcion")); break; }
    }

    Rectangle {
        anchors.fill: parent
        radius: baldosa.radio
        color: baldosa.seguro ? "#ffcc22"
             : baldosa.prendido ? (area.containsMouse ? Qt.lighter(baldosa.tono, 1.12) : baldosa.tono)
             : area.containsMouse ? Tema.panel.superficie : Tema.panel.fondo
        opacity: baldosa.ocupado ? 0.6 : 1
        Behavior on color { Tinte {} }
    }
    Icono {
        id: dibujo
        x: 11
        anchors.verticalCenter: parent.verticalCenter
        text: baldosa.icono
        tam: "grande"
        tono: baldosa.prendido || baldosa.seguro ? baldosa.letra : Tema.panel.textoSuave
    }
    Column {
        anchors.left: dibujo.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        Letra {
            width: parent.width
            text: baldosa.seguro ? baldosa.pregunta : baldosa.titulo
            osu: 15
            peso: Font.Bold
            tono: baldosa.letra
            wrapMode: baldosa.seguro ? Text.Wrap : Text.NoWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.9
        }
        Letra {
            width: parent.width
            visible: !baldosa.seguro && text !== ""
            text: baldosa.ocupado ? "Cambiando…" : baldosa.falla !== "" ? "No se pudo" : baldosa.detalle
            osu: 13
            peso: Font.Medium
            tono: baldosa.falla !== "" && !baldosa.ocupado ? "#ffcc22" : baldosa.prendido ? "#efe8ff" : Tema.panel.textoSuave
            elide: Text.ElideRight
        }
    }
    Suena { target: area; clic: false }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: baldosa.tocar()
    }
    Globo { visible: area.containsMouse && !baldosa.seguro && texto !== ""; texto: baldosa.falla || baldosa.ayuda }
    activeFocusOnTab: enabled
    Keys.onPressed: e => Tema.tecla(e, baldosa, () => baldosa.tocar())
    Enfoque {}
}
