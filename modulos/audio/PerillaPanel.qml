import QtQuick
import qs.nucleo

// Perilla del panel de Super+A: entra desde la izquierda en su turno; con `saliendo` regresa por ahi.
Perilla {
    id: perilla

    property bool saliendo: false
    property int turno: 0
    property bool listo: true           // false: aun no se sabe su valor

    tamano: 117
    anchoEtiqueta: 200
    enabled: listo

    opacity: llegada.opacidad * (listo ? 1 : 0.4)
    transform: Translate { x: llegada.corrida }
    Llegada { id: llegada; distancia: -(perilla.width + 60); escalon: 16; respuesta: 0.24; freno: 0.8 }
    Component.onCompleted: llegada.entrar(turno)
    onSaliendoChanged: { llegada.respuesta = saliendo ? 0.15 : 0.24; llegada.freno = saliendo ? 1 : 0.8; llegada.meta = saliendo ? 1 : 0; }
}
