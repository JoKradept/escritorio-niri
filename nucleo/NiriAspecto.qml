pragma Singleton

import QtQuick
import Quickshell
import qs.nucleo

// La parte "aspecto" de niri: la escriben juntas las secciones Aspecto y Fondo, porque es un solo archivo.
// Solo lleva lo que se cambio; sin cambios queda vacia y manda config.kdl.
Singleton {
    function escribir() { NiriAjustes.escribir("aspecto", texto()); }
    Connections { target: Preferencias; function onReemplazado() { NiriAjustes.escribir("aspecto", texto()); } }

    // niri usa #rrggbbaa y Qt #aarrggbb: se lee y se escribe a mano. Un gris no gira: regresa "".
    function hex(q) {
        const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2);
        return "#" + h(q.r) + h(q.g) + h(q.b) + (q.a < 1 ? h(q.a) : "");
    }
    function girado(css) {
        const m = /^#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/i.exec(css);
        let q;
        if (m) {
            const s = m[1].length < 5 ? m[1].split("").map(c => c + c).join("") : m[1];
            const n = i => parseInt(s.slice(i, i + 2), 16) / 255;
            q = Qt.rgba(n(0), n(2), n(4), s.length === 8 ? n(6) : 1);
        } else if (/^[a-z]+$/i.test(css)) q = Qt.color(css);
        if (!q || q.hslSaturation === 0) return "";
        return hex(Tema.girar(q));
    }
    function bloque(nombre, lineas) { return lineas.length ? nombre + " {\n" + lineas.join("\n").replace(/^/gm, "    ") + "\n}" : ""; }

    // Colores de una seccion de niri, girados como Tema.girar. `fabrica`: el color de niri si config.kdl no lo dice.
    function colores(camino, claves, fabrica) {
        const v = NiriAjustes.valores, lineas = [];
        for (const k of claves) {
            const grad = k.replace("color", "gradient"), de = camino + "." + grad + ".";
            // Un degradado gana sobre el color: se gira el degradado entero.
            if (v[de + "from"] !== undefined) {
                const props = [];
                let cambia = false;
                for (const c in v) {
                    if (!c.startsWith(de)) continue;
                    const p = c.slice(de.length), x = v[c][0];
                    const g = p === "from" || p === "to" ? girado(x) : "";
                    if (g !== "") cambia = true;
                    props.push(p + "=" + JSON.stringify(g !== "" ? g : x));
                }
                if (cambia) lineas.push(grad + " " + props.join(" "));
                continue;
            }
            const g = girado(NiriAjustes.base(camino + "." + k, fabrica?.[k] ?? ""));
            if (g !== "") lineas.push(k + " " + JSON.stringify(g));
        }
        return lineas;
    }

    function texto() {
        const partes = [];
        if (!Movimiento.elegida) partes.push(bloque("animations", ["off"]));
        else if (Movimiento.velocidad !== 1)
            partes.push(bloque("animations", ["slowdown " + (NiriAjustes.base("animations.slowdown", 1) / Movimiento.velocidad).toFixed(3)]));

        const layout = [];
        let recientes = "";
        if (Tema.tono !== 200) {
            const todos = ["active-color", "inactive-color"];
            layout.push(bloque("focus-ring", colores("layout.focus-ring", todos, { "active-color": "#7fc8ff" })));
            // El borde solo si config.kdl ya habla de el: asi no aparece donde no estaba.
            layout.push(bloque("border", colores("layout.border", todos)));
            layout.push(bloque("shadow", colores("layout.shadow", ["color", "inactive-color"])));
            layout.push(bloque("tab-indicator", colores("layout.tab-indicator", todos)));
            layout.push(bloque("insert-hint", colores("layout.insert-hint", ["color"], { "color": "#ffc87f80" })));
            recientes = bloque("recent-windows", [bloque("highlight", colores("recent-windows.highlight", ["active-color"]))].filter(x => x));
        }

        const igual = Preferencias.leer("fondo.tipo", "triangulos") === "color" && Preferencias.leer("fondo.niri", false);
        if (igual) layout.push("background-color " + JSON.stringify(hex(Tema.fondoColor)));
        partes.push(bloque("layout", layout.filter(x => x)), recientes);
        if (igual) partes.push(bloque("overview", ["backdrop-color " + JSON.stringify(hex(Tema.fondoColor))]));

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
