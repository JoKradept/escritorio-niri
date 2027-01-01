import QtQuick
import qs.nucleo

// `t`: los ms de Pulso mientras `activo`; si no, se queda quieto donde iba.
//   Ritmo { id: r; activo: visible }      opacity: 0.85 + 0.15 * Math.cos(r.t / 445)
QtObject {
    id: ritmo
    property bool activo: false
    property double t: 0
    property int cada: 1            // 2: la mitad de los pasos, todos a la vez, para que la ventana se dibuje menos
    property bool adorno: true      // false: informa (un nivel, un texto que corre), no se para en modo juego
    readonly property bool anda: activo && !(adorno && Juego.quieto)
    property bool contado: false
    function cuadrar(si) { if (si !== contado) { contado = si; Pulso.usan += si ? 1 : -1; if (!adorno) Pulso.informan += si ? 1 : -1; } }
    onAndaChanged: cuadrar(anda)
    Component.onCompleted: { t = Pulso.t; cuadrar(anda); }
    Component.onDestruction: cuadrar(false)
    readonly property Connections oye: Connections {
        target: Pulso
        enabled: ritmo.anda
        function onTChanged() { if (Pulso.paso % ritmo.cada === 0) ritmo.t = Pulso.t; }
    }
}
