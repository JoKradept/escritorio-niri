import QtQuick
import qs.nucleo

// Boton que pide un segundo clic: el primero solo pregunta, y se le olvida a los 3 s.
Boton {
    id: boton
    property string accion: ""
    property bool pregunta: false
    signal confirmado
    texto: pregunta ? "¿Seguro?" : accion
    primario: pregunta
    tono: Tema.rojo
    peligro: !pregunta
    onPulsado: { if (pregunta) confirmado(); pregunta = !pregunta; if (pregunta) olvida.restart(); }
    Timer { id: olvida; interval: 3000; onTriggered: boton.pregunta = false }
}
