pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Las frecuencias de lo que suena (espectro.py), para las barras de la galleta. Solo corre mientras alguien las usa.
Singleton {
    id: espectro
    property int usan: 0
    property string nuevo: ""
    property var mats: []               // 13 matrices de 16: la forma de pasarle 200 numeros a un shader
    function leer() {                   // lo llama quien dibuja, en su propio cuadro
        if (nuevo === "") return;
        let b = [];
        try { b = JSON.parse(nuevo); } catch (e) {}
        nuevo = "";
        const m = [];
        for (let k = 0; k < 13; k++) {
            const v = [];
            for (let f = 0; f < 4; f++) for (let c = 0; c < 4; c++) v.push(b[k * 16 + c * 4 + f] ?? 0);
            m.push(Qt.matrix4x4(...v));
        }
        mats = m;
    }
    Process {
        running: espectro.usan > 0
        command: ["python3", "-I", Quickshell.shellPath("nucleo/espectro.py")]
        stdout: SplitParser { onRead: t => espectro.nuevo = t }
        onRunningChanged: if (!running) { espectro.nuevo = ""; espectro.mats = []; }
    }
}
