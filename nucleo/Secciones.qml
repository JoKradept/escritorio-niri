pragma Singleton

import QtQuick
import Quickshell

// Lo que cada modulo aporta al panel de ajustes (modulo `ajustes`). Asi ningun modulo conoce a otro:
//   Component.onCompleted: Secciones.registrar("audio", 10, componente, "dispositivos", "Audio", "icono")     componente: un Bloque
// El titulo y el icono son los del renglon del indice mientras el bloque no esta cargado; sin titulo no sale.
//   Secciones.abrir("audio")      abre los ajustes en ese bloque
Singleton {
    id: secciones

    // Los grupos del indice, en orden. Dentro de cada uno manda `orden`.
    readonly property var grupos: [
        { v: "aspecto", t: "Aspecto" }, { v: "escritorio", t: "Escritorio" }, { v: "ventanas", t: "Ventanas" },
        { v: "dispositivos", t: "Dispositivos" }, { v: "red", t: "Red" }, { v: "sistema", t: "Sistema" }, { v: "ayuda", t: "Ayuda" }
    ]
    property var lista: []              // [{ nombre, orden, componente, grupo, titulo, icono }]
    property string destino: ""         // donde abrir ("" = arriba)
    property string regreso: ""         // panel al que regresa Atras ("" = cerrar)
    property string actual: ""          // bloque activo, mientras el panel esta abierto
    property string retenida: ""        // bloque que sigue cargado aunque se vea otro grupo (p. ej. tiene algo por confirmar)
    signal saltar

    function registrar(nombre, orden, componente, grupo, titulo, icono) {
        const va = g => grupos.findIndex(x => x.v === g);
        lista = lista.filter(s => s.nombre !== nombre).concat([{ nombre: nombre, orden: orden, componente: componente, grupo: grupo ?? "escritorio", titulo: titulo ?? "", icono: icono ?? "" }])
                     .sort((a, b) => va(a.grupo) - va(b.grupo) || a.orden - b.orden);
    }
    function quitar(nombre) { lista = lista.filter(s => s.nombre !== nombre); }
    function abrir(nombre, desde) {
        destino = nombre;
        regreso = desde ?? "";
        if (Paneles.activo === "ajustes") saltar();
        else Paneles.abrir("ajustes");
    }
}
