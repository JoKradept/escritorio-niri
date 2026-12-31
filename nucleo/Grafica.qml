import QtQuick
import qs.nucleo

// Grafica de lineas chiquita que se recorre (historial): hasta dos series de 0 a 1, la mas nueva a
// la derecha. Debajo de cada linea, un degradado de su tono. Para la barra: CPU, GPU, memoria...
//   Grafica { series: [historialA, historialB]; tonos: [Tema.rosa, Tema.azul]; puntos: 40 }
Item {
    id: grafica

    property var series: []                 // [[0..1, ...], ...] el ultimo valor es el actual
    property var tonos: [Tema.rosa, Tema.azul]
    property int puntos: 40                 // cuantos valores caben a lo ancho
    property real grosor: 1.5
    property bool fondo: true

    implicitWidth: 72
    implicitHeight: 28

    onSeriesChanged: lienzo.requestPaint()
    onWidthChanged: lienzo.requestPaint()
    onHeightChanged: lienzo.requestPaint()

    Forma {
        visible: grafica.fondo
        anchors.fill: parent
        inclinacion: 0
        radius: Tema.radioChico
        color: Tema.alfa(Tema.texto, 0.05)
    }

    Canvas {
        id: lienzo
        anchors.fill: parent
        anchors.margins: 2
        onPaint: {
            const g = getContext("2d");
            g.reset();
            const paso = width / Math.max(1, grafica.puntos - 1);
            // Las de atras primero: la primera serie queda encima.
            for (let s = grafica.series.length - 1; s >= 0; s--) {
                const v = (grafica.series[s] ?? []).slice(-grafica.puntos);
                if (v.length < 2) continue;
                const x0 = width - (v.length - 1) * paso;
                const y = val => height - Math.max(0, Math.min(1, val)) * (height - grafica.grosor) - grafica.grosor / 2;
                const tono = grafica.tonos[s] ?? Tema.texto;
                g.beginPath();
                g.moveTo(x0, y(v[0]));
                for (let i = 1; i < v.length; i++) g.lineTo(x0 + i * paso, y(v[i]));
                g.lineWidth = grafica.grosor;
                g.strokeStyle = tono;
                g.lineJoin = "round";
                g.stroke();
                g.lineTo(width, height);
                g.lineTo(x0, height);
                g.closePath();
                const d = g.createLinearGradient(0, 0, 0, height);
                d.addColorStop(0, Tema.alfa(tono, 0.35));
                d.addColorStop(1, Tema.alfa(tono, 0));
                g.fillStyle = d;
                g.fill();
            }
        }
    }
}
