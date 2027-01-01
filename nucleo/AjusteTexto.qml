import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste para escribir algo corto (FormTextBox de osu!):  AjusteTexto { etiqueta: "Carpeta"; valor: x; onCambiado: v => ... }
// Se guarda con Enter o al salir del campo. `valido`: funcion que dice si se acepta; si no, regresa lo que habia.
Item {
    id: fila
    property string etiqueta: ""
    property string palabras: ""            // otras palabras con las que la encuentra el buscador
    property string valor: ""
    property string pista: ""
    property var valido: null
    signal cambiado(string valor)

    onValorChanged: campo.text = valor
    function guardar() {
        const t = campo.text.trim();
        if (t === valor) return;
        if (valido && !valido(t)) { campo.text = valor; fondo.error(); return; }
        fondo.destello();
        cambiado(t);
        campo.text = Qt.binding(() => fila.valor);
    }

    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: letras.implicitHeight + 17

    FondoRenglon { id: fondo; anchors.fill: parent; encima: area.containsMouse; enfocado: campo.activeFocus }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: campo.forceActiveFocus() }
    Column {
        id: letras
        x: 9
        y: 9
        width: parent.width - 18
        spacing: 3
        Rotulo { width: parent.width; texto: fila.etiqueta }
        TextInput {
            id: campo
            width: parent.width
            activeFocusOnTab: true
            text: fila.valor
            color: Tema.texto
            selectionColor: Tema.panel.borde
            selectByMouse: true
            clip: true
            font.family: Tema.fuente
            font.pixelSize: Tema.letraOsu(16)
            font.weight: Font.Medium
            onActiveFocusChanged: if (activeFocus) selectAll(); else fila.guardar()
            onAccepted: fila.guardar()
            Letra { visible: campo.text === ""; text: fila.pista; osu: 16; peso: Font.Medium; tono: Tema.panel.textoTenue }
        }
    }
    Teclas { target: campo }
}
