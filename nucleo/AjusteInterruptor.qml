import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste de si o no, como la configuracion de osu!: tarjeta con la etiqueta a la
// izquierda y el interruptor pildora a la derecha. Un clic en cualquier parte lo cambia.
Item {
    id: fila

    property string etiqueta: ""
    property string detalle: ""             // segunda linea, mas chica
    property string palabras: ""            // otras palabras con las que la encuentra el buscador
    property var predeterminado: undefined  // con uno, asoma el ↺ cuando esta distinto
    property bool activo: false
    property bool habilitado: true
    property color tono: Tema.morado
    signal cambiado(bool valor)

    Layout.fillWidth: true
    implicitWidth: 420
    implicitHeight: detalle === "" ? 50 : Math.max(50, letras.implicitHeight + 18)
    opacity: habilitado ? 1 : 0.45

    Forma {
        anchors.fill: parent
        radius: Tema.radioForma + 4
        color: area.containsMouse ? Tema.superficie2 : Tema.superficie
        Behavior on color { Tinte {} }
    }
    Column {
        id: letras
        x: 16
        width: control.x - 28
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Texto { width: parent.width; text: fila.etiqueta; tipo: "control" }
        Texto { width: parent.width; visible: text !== ""; text: fila.detalle; tipo: "detalle"; tono: Tema.textoSuave; wrapMode: Text.Wrap }
    }
    Suena { target: area; prendido: fila.activo }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: fila.habilitado
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fila.cambiado(!fila.activo)
    }
    Interruptor {
        id: control
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        pildora: true
        tono: Qt.lighter(fila.tono, 1.15)
        activo: fila.activo
        enabled: fila.habilitado
        onCambiado: v => fila.cambiado(v)
    }

    Asomo {
        mostrar: fila.habilitado && fila.predeterminado !== undefined && fila.predeterminado !== fila.activo
        radio: Tema.radioForma + 4
        onPulsado: fila.cambiado(fila.predeterminado)
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: fila.habilitado
    Keys.onPressed: e => Tema.tecla(e, fila, () => { if (fila.habilitado) fila.cambiado(!fila.activo); })
    Enfoque {}
}
