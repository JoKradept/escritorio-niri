.pragma library

// Arma la parte "entrada" de niri con lo que se cambio en los ajustes.
//   p: las Preferencias     base: NiriAjustes.valores (tu config.kdl)     sistema: lo de localectl
// Las prefs de aparatos se llaman como el nodo de niri: "touchpad.tap", "raton.accel-speed".

var SECCIONES = { raton: "mouse", touchpad: "touchpad", trackpoint: "trackpoint", tableta: "tablet", tactil: "touch" };
var XKB = ["distribuciones", "cambio", "mayus", "componer"];
var TECLADO = { retraso: "repeat-delay", ritmo: "repeat-rate", porVentana: "track-layout", bloqNum: "numlock" };
var GRUPOS = { cambio: /^grp:/, mayus: /^(caps:|ctrl:(nocaps|swapcaps)$)/, componer: /^compose:/ };

function primero(base, clave) { const v = base[clave]; return v === undefined ? undefined : v[0]; }

// La distribucion que niri usa sin contar los ajustes: la de config.kdl o, si no dice nada, la de localectl.
function xkbBase(base, sistema) {
    const propia = Object.keys(base).some(k => k.indexOf("input.keyboard.xkb.") === 0);
    const de = k => propia ? String(primero(base, "input.keyboard.xkb." + k) || "") : String((sistema || {})[k] || "");
    return { propia: propia, layout: de("layout"), variant: de("variant"), options: de("options"), model: de("model"),
             rules: propia ? de("rules") : "", file: propia ? de("file") : "" };
}
// [{ d: "us", v: "intl" }]
function lista(x) {
    const v = x.variant.split(",");
    return (x.layout || "us").split(",").map((d, i) => ({ d: d.trim(), v: (v[i] || "").trim() }));
}
function opciones(texto) { return texto.split(",").map(o => o.trim()).filter(o => o !== ""); }
function opcionDe(texto, grupo) { return opciones(texto).find(o => GRUPOS[grupo].test(o)) || ""; }
function ponerOpcion(texto, grupo, nueva) {
    return opciones(texto).filter(o => !GRUPOS[grupo].test(o)).concat(nueva ? [nueva] : []).join(",");
}

function numero(n, decimal) { return decimal && Number.isInteger(n) ? n.toFixed(1) : String(Math.round(n * 1e6) / 1e6); }
function atomo(a, decimal) { return typeof a === "string" ? JSON.stringify(a) : typeof a === "number" ? numero(a, decimal) : String(a); }

function teclado(p, base, sistema) {
    const l = [];
    if (XKB.some(k => p["teclado." + k] !== undefined)) {
        const x = xkbBase(base, sistema);
        if (x.file === "") {
            const d = p["teclado.distribuciones"] || lista(x);
            let o = x.options;
            for (const g in GRUPOS) if (p["teclado." + g] !== undefined) o = ponerOpcion(o, g, p["teclado." + g]);
            const campos = [["layout", d.map(e => e.d).join(",")], ["variant", d.map(e => e.v).join(",")], ["options", o], ["model", x.model], ["rules", x.rules]];
            l.push("xkb {");
            for (const [k, v] of campos) if (k === "layout" || v.replace(/,/g, "") !== "") l.push("    " + k + " " + JSON.stringify(v));
            l.push("}");
        }
    }
    for (const k in TECLADO) {
        const v = p["teclado." + k];
        if (v === undefined) continue;
        if (k === "porVentana") l.push("track-layout " + JSON.stringify(v ? "window" : "global"));
        else if (k === "bloqNum") l.push(v ? "numlock" : "numlock false");
        else l.push(TECLADO[k] + " " + Math.round(v));
    }
    return l;
}

// niri reemplaza estas secciones enteras: se parte de tu config y encima va lo cambiado.
function aparato(p, base, pref, seccion) {
    const mias = Object.keys(p).filter(k => k.indexOf(pref + ".") === 0);
    if (mias.length === 0) return null;
    const n = {}, antes = "input." + seccion + ".";
    for (const k in base) {
        if (k.indexOf(antes) !== 0) continue;
        const [nodo, prop] = k.slice(antes.length).split(".");
        if (!n[nodo]) n[nodo] = { args: [], props: {} };
        if (prop) n[nodo].props[prop] = base[k][0]; else n[nodo].args = base[k];
    }
    // Un nodo con solo propiedades no trae el `true` de las banderas.
    for (const k in n) if (Object.keys(n[k].props).length && n[k].args.length === 1 && n[k].args[0] === true) n[k].args = [];
    const poner = (nodo, v) => { n[nodo] = { args: [v], props: {} }; };
    for (const clave of mias) {
        const nodo = clave.slice(pref.length + 1), v = p[clave];
        if (nodo === "area") {
            // Solo una parte del centro de la tableta cubre toda la pantalla.
            const s = v / 100, a = 1 / s, c = -(1 - s) / (2 * s);
            n["calibration-matrix"] = { args: [a, 0, c, 0, a, c], props: {} };
        } else if (nodo === "destino") {
            delete n["map-to-output"]; delete n["map-to-focused-output"]; delete n["map-to-focused-window"];
            if (v === "*") poner("map-to-focused-output", true);
            else if (v !== "") poner("map-to-output", v);
        } else if (v === "" || (v === false && nodo !== "drag")) delete n[nodo];
        else poner(nodo, v);
    }
    return Object.keys(n).map(k => {
        const x = n[k], bandera = x.args.length === 1 && x.args[0] === true && k !== "drag";
        if (x.args.length === 1 && x.args[0] === false && k !== "drag" && k !== "numlock") return "";
        const args = bandera ? [] : x.args.map(a => atomo(a, k === "calibration-matrix"));
        const props = Object.keys(x.props).map(q => q + "=" + atomo(x.props[q]));
        return [k].concat(args, props).join(" ");
    }).filter(t => t !== "");
}

function generar(p, base, sistema) {
    const partes = [["keyboard", teclado(p, base, sistema)]];
    for (const pref in SECCIONES) partes.push([SECCIONES[pref], aparato(p, base, pref, SECCIONES[pref])]);
    const dentro = partes.filter(s => s[1] !== null && (s[0] !== "keyboard" || s[1].length))
        .map(s => "    " + s[0] + " {\n" + s[1].map(t => "        " + t + "\n").join("") + "    }\n").join("");
    return dentro === "" ? "" : "input {\n" + dentro + "}\n";
}
