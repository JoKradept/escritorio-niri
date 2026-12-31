import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Lo que lleve dentro aparece deslizandose. Sirve para cualquier componente:
//   Entrada { Boton { texto: "Hola" } }
// Varias Entradas hermanas entran en cascada, en orden; `turno` lo cambia a mano.
// Se repite cada vez que vuelve a hacerse visible, o con `entrar()`.
ColumnLayout {
    id: entrada

    property string desde: "derecha"      // o "izquierda"
    property real distancia: 60
    property int turno: -1                // -1: su lugar entre las Entradas hermanas
    property alias escalon: llegada.escalon    // ms entre una y la siguiente

    readonly property bool esEntrada: true
    readonly property real corrida: llegada.corrida
    transform: Translate { x: entrada.corrida }      // Seccion y Panel ponen el suyo y suman `corrida`
    opacity: llegada.opacidad
    Llegada { id: llegada; distancia: entrada.desde === "izquierda" ? -entrada.distancia : entrada.distancia }

    function entrar() { llegada.entrar(turno >= 0 ? turno : llegada.lugarDe(entrada, "esEntrada")); }

    Component.onCompleted: if (visible) entrar()
    onVisibleChanged: if (visible) entrar()
}
