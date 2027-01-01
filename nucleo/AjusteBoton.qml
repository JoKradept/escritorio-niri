import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste con un boton a la derecha (FormButton de osu!):
//   AjusteBoton { etiqueta: "Papelera"; detalle: "1.2 GB"; texto: "Vaciar"; onPulsado: ... }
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
    property color tono: Tema.panel.boton
    signal pulsado
    property string textoAntes: ""          // un segundo boton, a la izquierda
    signal antes

    property bool seguro: false
    Timer { id: duda; interval: 4000; onTriggered: fila.seguro = false }
    function tocar() {
        if (confirmar && !seguro) { seguro = true; duda.restart(); return; }
        seguro = false;
        fondo.destello();
        pulsado();
    }

    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: Math.max(50, letras.implicitHeight + 18)

    HoverHandler { id: sobre }
    FondoRenglon { id: fondo; anchors.fill: parent; encima: sobre.hovered; apagado: !fila.habilitado }
    Column {
        id: letras
        x: 9
        width: botones.x - 19
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Rotulo { width: parent.width; texto: fila.etiqueta; osu: 16; tono: fila.habilitado ? Tema.texto : Tema.panel.borde }
        Letra { width: parent.width; visible: text !== ""; text: fila.detalle; osu: 13; peso: Font.Medium; tono: fila.habilitado ? Tema.panel.contenido : Tema.panel.borde; wrapMode: Text.Wrap; elide: Text.ElideNone }
    }
    Row {
        id: botones
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        BotonAjuste {
            visible: fila.textoAntes !== ""
            texto: fila.textoAntes
            habilitado: fila.habilitado
            onPulsado: fila.antes()
        }
        BotonAjuste {
            visible: fila.texto !== "" || fila.icono !== ""
            width: fila.textoAntes !== "" ? implicitWidth : Math.max(implicitWidth, (fila.width - 14) * 0.45)
            texto: fila.seguro ? fila.pregunta : fila.texto
            icono: fila.icono
            tono: fila.seguro ? "#cc3378" : fila.tono
            habilitado: fila.habilitado
            onPulsado: fila.tocar()
        }
    }
}
