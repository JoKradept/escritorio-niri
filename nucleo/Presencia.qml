import QtQuick
import qs.nucleo

// Entrar y salir con animacion, para algo que a veces esta y a veces no:
//   Presencia { id: esta; mostrar: aviso.mostrar }
//   visible: esta.viva     opacity: esta.opacidad     implicitHeight: alto * esta.lugar
// Al salir regresa por donde llego y cierra su hueco; si cambia a medio camino, se devuelve.
Resorte {
    id: presencia

    property bool mostrar: true
    property real distancia: -40            // de donde llega (negativa: izquierda)
    readonly property bool viva: mostrar || valor > 0.004 || espacio.valor > 0.004
    readonly property real corrida: distancia * (1 - valor)
    readonly property real opacidad: Math.max(0, Math.min(1, valor * 1.6))
    readonly property real lugar: Math.max(0, espacio.valor)    // 0..1: el hueco que ocupa

    inicio: 0
    meta: mostrar ? 1 : 0
    respuesta: mostrar ? 0.4 : 0.26
    freno: mostrar ? 0.78 : 1

    // El hueco: al salir se cierra un poco despues de que se fue; al crearse ya esta abierto.
    readonly property Resorte espacio: Resorte {
        meta: presencia.mostrar ? 1 : 0
        respuesta: presencia.mostrar ? 0.28 : 0.34
        freno: 1
        onMetaChanged: if (meta === 0 && lista) retraso = 0.08
    }
}
