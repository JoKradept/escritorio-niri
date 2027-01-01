import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste de si o no (FormCheckBox de osu!). Un clic en cualquier parte lo cambia.
Item {
    id: fila

    property string etiqueta: ""
    property string detalle: ""             // sale al pasar el raton por el nombre; apagada, a la vista
    property string palabras: ""            // otras palabras con las que la encuentra el buscador
    property var predeterminado: undefined  // con uno, asoma el ↺ cuando esta distinto
    property bool activo: false
    property bool habilitado: true
    signal cambiado(bool valor)
    readonly property real inclinacion: 0   // para Enfoque

    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: letras.implicitHeight + 19
    onActivoChanged: fondo.destello()

    FondoRenglon { id: fondo; anchors.fill: parent; encima: area.containsMouse; apagado: !fila.habilitado }
    Suena { target: area; prendido: fila.activo }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: fila.habilitado
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fila.cambiado(!fila.activo)
    }
    Column {
        id: letras
        x: 9
        width: parent.width - 79
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Rotulo { width: parent.width; texto: fila.etiqueta; ayuda: fila.habilitado ? fila.detalle : ""; tono: fila.habilitado ? Tema.panel.contenido : Tema.panel.borde }
        Letra { width: parent.width; visible: !fila.habilitado && text !== ""; text: fila.detalle; osu: 13; peso: Font.Medium; tono: Tema.panel.textoTenue; wrapMode: Text.Wrap; elide: Text.ElideNone }
    }
    Interruptor {
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        activo: fila.activo
        habilitado: fila.habilitado
        activeFocusOnTab: false
        onCambiado: v => fila.cambiado(v)
    }
    Asomo {
        mostrar: fila.habilitado && fila.predeterminado !== undefined && fila.predeterminado !== fila.activo
        onPulsado: fila.cambiado(fila.predeterminado)
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: fila.habilitado
    Keys.onPressed: e => Tema.tecla(e, fila, () => { if (fila.habilitado) fila.cambiado(!fila.activo); })
    Enfoque {}
}
