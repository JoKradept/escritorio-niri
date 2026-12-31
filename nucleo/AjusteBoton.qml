import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste con un boton a la derecha:  AjusteBoton { etiqueta: "Papelera"; detalle: "1.2 GB"; texto: "Vaciar"; onPulsado: ... }
// Con `confirmar`, el primer clic solo pregunta.
Item {
    id: fila
    property string etiqueta: ""
    property string detalle: ""
    property string palabras: ""            // otras palabras con las que la encuentra el buscador
    property string texto: ""
    property string icono: ""
    property bool habilitado: true
    property bool confirmar: false
    property string pregunta: "¿Seguro?"
    property color tono: Tema.morado
    signal pulsado
    property string textoAntes: ""          // un segundo boton, a la izquierda
    signal antes

    property bool seguro: false
    Timer { id: duda; interval: 4000; onTriggered: fila.seguro = false }
    function tocar() {
        if (confirmar && !seguro) { seguro = true; duda.restart(); return; }
        seguro = false;
        pulsado();
    }

    Layout.fillWidth: true
    implicitWidth: 420
    implicitHeight: Math.max(50, letras.implicitHeight + 18)
    opacity: habilitado ? 1 : 0.45

    Forma { anchors.fill: parent; radius: Tema.radioForma + 4; color: Tema.superficie }
    Column {
        id: letras
        x: 16
        width: botones.x - 28
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Texto { width: parent.width; text: fila.etiqueta; tipo: "control" }
        Texto { width: parent.width; visible: text !== ""; text: fila.detalle; tipo: "detalle"; tono: Tema.textoSuave; wrapMode: Text.Wrap }
    }
    Row {
        id: botones
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Boton {
            visible: fila.textoAntes !== ""
            texto: fila.textoAntes
            enabled: fila.habilitado
            onPulsado: fila.antes()
        }
        Boton {
            visible: fila.texto !== "" || fila.icono !== ""
            texto: fila.seguro ? fila.pregunta : fila.texto
            icono: fila.icono
            primario: true
            tono: fila.seguro ? Tema.naranja : fila.tono
            enabled: fila.habilitado
            onPulsado: fila.tocar()
        }
    }
}
