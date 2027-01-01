pragma Singleton

import QtQuick
import Quickshell
import qs.nucleo

// La parte "aspecto" de niri: la escriben juntas las secciones Aspecto y Fondo, porque es un solo archivo.
// Solo lleva lo que se cambio; sin cambios queda vacia y manda config.kdl.
Singleton {
    function escribir() { NiriAjustes.escribir("aspecto", texto()); }
    Connections { target: Preferencias; function onReemplazado() { NiriAjustes.escribir("aspecto", texto()); } }

    function bloque(nombre, lineas) { return lineas.length ? nombre + " {\n" + lineas.join("\n").replace(/^/gm, "    ") + "\n}" : ""; }

    function texto() {
        const partes = [];
        if (!Movimiento.elegida) partes.push(bloque("animations", ["off"]));
        else if (Movimiento.velocidad !== 1)
            partes.push(bloque("animations", ["slowdown " + (NiriAjustes.base("animations.slowdown", 1) / Movimiento.velocidad).toFixed(3)]));

        const layout = [];
        const igual = Preferencias.leer("fondo.tipo", "triangulos") === "color" && Preferencias.leer("fondo.niri", false);
        if (igual) layout.push("background-color " + JSON.stringify("" + Tema.fondoColor));
        partes.push(bloque("layout", layout));
        if (igual) partes.push(bloque("overview", ["backdrop-color " + JSON.stringify("" + Tema.fondoColor)]));

        const cursor = [], tema = Preferencias.leer("aspecto.cursorTema", ""), tam = Preferencias.leer("aspecto.cursorTamano", 0);
        const teclear = Preferencias.leer("aspecto.cursorEscribir"), quieto = Preferencias.leer("aspecto.cursorQuieto");
        if (tema !== "") cursor.push("xcursor-theme " + JSON.stringify(tema));
        if (tam > 0) cursor.push("xcursor-size " + Math.round(tam));
        if (teclear !== undefined) cursor.push("hide-when-typing " + (teclear === true));
        // niri no deja apagarlo desde otro archivo: "nunca" es un dia entero.
        if (quieto > 0) cursor.push("hide-after-inactive-ms " + Math.round(quieto * 1000));
        else if (quieto === 0 && NiriAjustes.tiene("cursor.hide-after-inactive-ms")) cursor.push("hide-after-inactive-ms 86400000");
        partes.push(bloque("cursor", cursor));

        const t = partes.filter(x => x).join("\n");
        return t === "" ? "" : t + "\n";
    }
}
