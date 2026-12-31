import QtQuick
import qs.nucleo

// Los sonidos de un control: al pasar el raton y al hacer clic.
//   Suena { target: area; tipo: "button" }          "default", "button", "button-sidebar", "tabselect", "dialog-ok"...
//   Suena { target: area; prendido: fila.activo }   un interruptor: suena distinto al prender y al apagar
// `clic: false`: solo el del raton encima (el clic lo hace sonar quien sabe que paso).
Connections {
    property string tipo: "default"
    property bool clic: true
    property var prendido: undefined
    property bool estaba: false         // antes del clic: cuando llega onClicked ya pudo cambiar
    function onEntered() { Sonidos.pasar(tipo); }
    function onPressed() { estaba = prendido === true; }
    function onClicked() {
        if (!clic) return;
        if (prendido === undefined) Sonidos.clic(tipo);
        else Sonidos.interruptor(!estaba);
    }
}
