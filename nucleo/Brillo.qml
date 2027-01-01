pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Brillo de cada monitor (brillo.py): el de la laptop con brightnessctl y los externos con ddcutil, por
// el cable. Leer los externos tarda un par de segundos, asi que solo se hace al abrir donde se ve o al
// usar la rueda en el icono.
Singleton {
    id: brillo

    property var monitores: []          // [{ puerto, tipo, ref, valor, maximo }]
    property bool hayDdcutil: true
    property bool leido: false
    readonly property bool leyendo: lector.running
    readonly property var puertos: Array.from(Quickshell.screens).map(s => s.name)
    onPuertosChanged: leido = false
    // Encendidos, pero que no dejan cambiar su brillo (o falta ddcutil).
    readonly property var sinBrillo: leido ? puertos.filter(p => !monitores.some(m => m.puerto === p)) : []
    readonly property string guion: Quickshell.shellPath("nucleo/brillo.py")

    function leer() { if (!lector.running && !escritor.running) lector.running = true; }
    Process {
        id: lector
        command: ["python3", "-I", brillo.guion, "listar", ...brillo.puertos]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    brillo.hayDdcutil = d.ddcutil;
                    // Lo que se movio mientras leia manda sobre lo leido.
                    brillo.monitores = d.monitores.map(m => brillo.pendiente[m.puerto] !== undefined ? Object.assign(m, { valor: brillo.pendiente[m.puerto] }) : m);
                    brillo.leido = true;
                } catch (e) { brillo.debe = 0; }
            }
        }
        onExited: brillo.escribir()
    }

    // Se ve al instante y se manda de a uno: ddcutil tarda, y al arrastrar solo importa el ultimo valor.
    property var pendiente: ({})
    function poner(puerto, v) {
        v = Math.max(0.05, Math.min(1, v));         // en 0 algunas pantallas se apagan
        monitores = monitores.map(m => m.puerto === puerto ? Object.assign({}, m, { valor: v }) : m);
        pendiente[puerto] = v;
        escribir();
    }
    function todos(v) { for (const m of monitores) poner(m.puerto, v); }
    readonly property real promedio: monitores.length ? monitores.reduce((n, m) => n + m.valor, 0) / monitores.length : 0
    // La rueda: la primera vez, sin haber leido, solo lee.
    function mover(d) { if (!leido) { leer(); return; } for (const m of monitores) poner(m.puerto, m.valor + d); }
    // Las teclas: la primera vez lee y despues aplica todo lo pedido mientras tanto.
    property real debe: 0
    function tecla(d) { if (leido) mover(d); else { debe += d; leer(); } }
    onLeidoChanged: if (leido && debe !== 0) { const d = debe; debe = 0; mover(d); }
    function escribir() {
        if (escritor.running || lector.running) return;
        const p = Object.keys(pendiente)[0];
        if (p === undefined) return;
        const m = monitores.find(m => m.puerto === p), v = pendiente[p];
        delete pendiente[p];
        if (!m) { escribir(); return; }
        escritor.command = ["python3", "-I", guion, "poner", m.tipo, m.ref, String(m.maximo), String(v)];
        escritor.running = true;
    }
    Process {
        id: escritor
        onExited: { brillo.escribir(); if (brillo.debe !== 0) brillo.leer(); }      // teclas que llegaron mientras escribia
    }
}
