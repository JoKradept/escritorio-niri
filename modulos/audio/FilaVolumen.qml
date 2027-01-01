import QtQuick
import QtQuick.Layouts
import qs.nucleo
import "util.js" as Util

// Renglon de volumen del menu: silenciar (redondo) y la barra. Uno o varios nodos juntos.
RowLayout {
    id: fila

    property var nodos: []
    property string etiqueta: "Volumen"
    property color tono: Tema.panel.acento
    property bool rueda: true
    readonly property var nodo: nodos.length ? nodos[0] : null
    readonly property bool listo: nodo !== null && nodo.ready && nodo.audio !== null    // antes de `ready` el volumen dice 0
    readonly property bool callado: listo ? nodo.audio.muted : false
    readonly property bool salida: Volumen.esSalida(nodo)
    readonly property bool entrada: nodo !== null && Util.esEntrada(nodo)

    Layout.fillWidth: true
    spacing: 14
    enabled: listo
    opacity: listo ? 1 : 0.4

    BotonRedondo {
        tamano: 38
        icono: Util.iconoVolumen(1, fila.callado, fila.entrada)
        onPulsado: {
            const callar = !fila.callado;
            for (const n of fila.nodos) if (n.audio) n.audio.muted = callar;
        }
    }
    Ajuste {
        etiqueta: fila.etiqueta
        valor: fila.listo ? Volumen.leer(fila.nodo) : 0
        maximo: fila.salida ? Volumen.tope : fila.entrada ? 1 : 1.5          // PipeWire puede amplificar las aplicaciones
        predeterminado: fila.salida ? NaN : 1
        peligro: fila.entrada ? NaN : 1
        tonoPeligro: fila.callado ? Tema.panel.borde : Tema.naranja
        paso: 0.05
        rueda: fila.rueda
        textoValor: fila.callado ? "silenciado" : Math.round(valor * 100) + "%"
        tono: fila.callado ? Tema.panel.borde : fila.tono
        onMovido: v => {
            for (const n of fila.nodos) {
                if (!n.audio) continue;
                Volumen.poner(n, v);
                if (n.audio.muted && v > 0) n.audio.muted = false;
            }
        }
    }
}
