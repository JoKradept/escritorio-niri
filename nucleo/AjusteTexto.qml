import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste para escribir algo corto:  AjusteTexto { etiqueta: "Carpeta"; valor: x; onCambiado: v => ... }
// Se guarda con Enter o al salir del campo. `valido`: funcion que dice si se acepta; si no, regresa lo que habia.
Item {
    id: fila
    property string etiqueta: ""
    property string palabras: ""            // otras palabras con las que la encuentra el buscador
    property string valor: ""
    property string pista: ""
    property real anchoCampo: 190
    property var valido: null
    signal cambiado(string valor)

    onValorChanged: campo.texto = valor
    function guardar() {
        const t = campo.texto.trim();
        if (t === valor) return;
        if (valido && !valido(t)) { campo.texto = valor; return; }
        cambiado(t);
        campo.texto = Qt.binding(() => fila.valor);
    }

    Layout.fillWidth: true
    implicitWidth: 420
    implicitHeight: 50

    Forma { anchors.fill: parent; radius: Tema.radioForma + 4; color: Tema.superficie }
    Texto { x: 16; width: campo.x - 28; anchors.verticalCenter: parent.verticalCenter; text: fila.etiqueta; tipo: "control" }
    CampoClave {
        id: campo
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: fila.anchoCampo
        height: 36
        secreto: false
        letra: 14
        pista: fila.pista
        texto: fila.valor
        onAceptado: fila.guardar()
        onEscribiendoChanged: if (!escribiendo) fila.guardar()
    }
}
