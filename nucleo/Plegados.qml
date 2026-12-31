pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Que secciones de las ventanitas cambio el usuario respecto a como empiezan (Rubro): se recuerda en ~/.local/state.
Singleton {
    id: plegados
    property var cuales: []
    function alternar(clave) {
        cuales = cuales.includes(clave) ? cuales.filter(c => c !== clave) : [...cuales, clave];
        archivo.setText(JSON.stringify(cuales) + "\n");
    }
    FileView {
        id: archivo
        path: Quickshell.statePath("plegados.json")
        blockLoading: true
        printErrors: false
        onLoaded: { try { const d = JSON.parse(text()); if (Array.isArray(d)) plegados.cuales = d; } catch (e) {} }
    }
}
