pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Lo que se elige en los ajustes (Super+O), en un solo archivo facil de leer y de compartir:
//   ~/.config/escritorio/ajustes.json      { "aspecto.escala": 1, "teclado.repeticion": 25 }
// Solo guarda lo que se cambio: lo demas usa el valor de fabrica que da quien lo lee.
//   Preferencias.leer("aspecto.escala", 1)      en un binding se actualiza solo
//   Preferencias.poner("aspecto.escala", 1.2)     undefined: vuelve al de fabrica
// Lo leen tambien el bloqueo y la pantalla de entrada (sin archivo, todo queda de fabrica).
Singleton {
    id: pref

    readonly property string carpeta: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/escritorio"
    property var valores: ({})

    function leer(clave, fabrica) { const v = valores[clave]; return v === undefined ? fabrica : v; }
    function cambiada(clave) { return valores[clave] !== undefined; }
    function poner(clave, v) { ponerVarias({ [clave]: v }); }
    function ponerVarias(cambios) {
        const d = Object.assign({}, valores);
        for (const k in cambios) if (cambios[k] === undefined) delete d[k]; else d[k] = cambios[k];
        valores = d;
        graba.restart();
    }
    signal reemplazado                  // los modulos vuelven a escribir su parte de niri
    function reemplazar(todo) { valores = todo; graba.restart(); reemplazado(); }     // importar o restablecer

    Timer { id: graba; interval: 300; onTriggered: archivo.setText(JSON.stringify(pref.valores, null, 2) + "\n") }
    Component.onDestruction: if (graba.running) archivo.setText(JSON.stringify(valores, null, 2) + "\n")
    FileView {
        id: archivo
        // Cargado al nacer: quien pregunta al arrancar (la escala) ya ve lo guardado.
        Component.onCompleted: waitForJob()
        path: pref.carpeta + "/ajustes.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: if (!graba.running) reload()
        onLoaded: {
            if (graba.running) return;      // hay un cambio por guardar: manda ese
            try {
                const d = JSON.parse(text());
                if (d && typeof d === "object" && !Array.isArray(d) && JSON.stringify(d) !== JSON.stringify(pref.valores)) pref.valores = d;
            } catch (e) {
                // Editado a mano con un error: el siguiente cambio lo reemplaza, asi que queda copia.
                if (text().trim() !== "") Quickshell.execDetached(["cp", "--", path, path + ".roto"]);
            }
        }
    }
}
