.pragma library

// Lo de fabrica segun tu configuracion (`base` = NiriAjustes.valores, sin nuestras partes) y el KDL de lo cambiado.

const ANCHOS = [0.33333, 0.5, 0.66667, 1];
const ESQUINAS = ["top-left", "top-right", "bottom-left", "bottom-right"];

function fabrica(base) {
    const hay = k => base[k] !== undefined;
    const de = (k, d) => hay(k) ? base[k][0] : d;
    const si = k => hay(k) && base[k][0] !== false;
    const bajo = k => Object.keys(base).some(x => x === k || x.indexOf(k + ".") === 0);
    const p = de("layout.default-column-width.proportion", undefined);
    const esquinas = ESQUINAS.filter(e => si("gestures.hot-corners." + e));
    const limite = parseFloat(de("input.focus-follows-mouse.max-scroll-amount", "-1"));
    return {
        espacio: de("layout.gaps", 16),
        ancho: ANCHOS.find(a => Math.abs(a - p) < 0.01) ?? "base",
        centrar: de("layout.center-focused-column", "never"),
        unica: si("layout.always-center-single-column"),
        izquierda: de("layout.struts.left", 0), derecha: de("layout.struts.right", 0),
        arriba: de("layout.struts.top", 0), abajo: de("layout.struts.bottom", 0),
        anillo: !hay("layout.focus-ring.off"), anilloAncho: de("layout.focus-ring.width", 4),
        // niri prende el borde con solo declarar su seccion sin `off`.
        borde: bajo("layout.border") && !hay("layout.border.off"), bordeAncho: de("layout.border.width", 4),
        sombra: si("layout.shadow.on") && !hay("layout.shadow.off"),
        sombraSuave: de("layout.shadow.softness", 30), sombraTamano: de("layout.shadow.spread", 5),
        radio: de("window-rule.geometry-corner-radius", 0),
        opacidad: Math.round(100 * de("window-rule-sin-foco.opacity", de("window-rule.opacity", 1))),
        sigue: bajo("input.focus-follows-mouse"), limite: limite,
        salta: bajo("input.warp-mouse-to-focus"),
        regresa: si("input.workspace-auto-back-and-forth"),
        vacio: si("layout.empty-workspace-above-first"),
        esquina: hay("gestures.hot-corners.off") ? "no" : esquinas.join("+") || "top-left",
        zoom: Math.round(100 * de("overview.zoom", 0.5)),
        pegar: !si("clipboard.disable-primary"),
        ayuda: !si("hotkey-overlay.skip-at-startup"),
        pestanas: de("layout.default-column-display", "normal"),
        lado: de("layout.tab-indicator.position", "left"),
        unaSola: si("layout.tab-indicator.hide-when-single-tab")
    };
}

// `c`: solo lo que el usuario cambio (viene de ajustes.json: los numeros se revisan, los textos van escapados).
function kdl(c, base) {
    const f = fabrica(base);
    const hay = k => c[k] !== undefined;
    const num = k => hay(k) && isFinite(Number(c[k]));
    const txt = v => JSON.stringify(String(v));
    const bloque = (nombre, l) => l.length ? [nombre + " {"].concat(l.map(x => "    " + x.split("\n").join("\n    ")), ["}"]).join("\n") : "";
    const bandera = (k, nombre) => hay(k) ? [nombre + (c[k] ? "" : " false")] : [];

    const layout = [];
    if (num("espacio")) layout.push("gaps " + Number(c.espacio));
    if (num("ancho")) layout.push(bloque("default-column-width", ["proportion " + Number(c.ancho).toFixed(5) + ";"]));
    if (hay("centrar")) layout.push("center-focused-column " + txt(c.centrar));
    layout.push(...bandera("unica", "always-center-single-column"), ...bandera("vacio", "empty-workspace-above-first"));
    if (hay("pestanas")) layout.push("default-column-display " + txt(c.pestanas));
    // struts no se combina: se escriben los cuatro lados.
    const lados = [["izquierda", "left"], ["derecha", "right"], ["arriba", "top"], ["abajo", "bottom"]];
    if (lados.some(l => num(l[0])))
        layout.push(bloque("struts", lados.map(l => l[1] + " " + Number(num(l[0]) ? c[l[0]] : f[l[0]]))));
    if (hay("anillo") || num("anilloAncho"))
        layout.push(bloque("focus-ring", [(c.anillo ?? f.anillo) ? "on" : "off"].concat(num("anilloAncho") ? ["width " + Number(c.anilloAncho)] : [])));
    // Siempre con on u off: solo con el ancho, niri prenderia el borde.
    if (hay("borde") || num("bordeAncho"))
        layout.push(bloque("border", [(c.borde ?? f.borde) ? "on" : "off"].concat(num("bordeAncho") ? ["width " + Number(c.bordeAncho)] : [])));
    const sombra = hay("sombra") ? [c.sombra ? "on" : "off"] : [];
    if (num("sombraSuave")) sombra.push("softness " + Number(c.sombraSuave));
    if (num("sombraTamano")) sombra.push("spread " + Number(c.sombraTamano));
    layout.push(bloque("shadow", sombra));
    const tira = hay("lado") ? ["position " + txt(c.lado)] : [];
    tira.push(...bandera("unaSola", "hide-when-single-tab"));
    layout.push(bloque("tab-indicator", tira));

    const entrada = [];
    // Estas dos solo se pueden prender: niri no las apaga desde un archivo incluido.
    if ((c.sigue || f.sigue) && (c.sigue || num("limite"))) {
        const limite = Number(num("limite") ? c.limite : f.limite);
        entrada.push("focus-follows-mouse" + (limite >= 0 ? " max-scroll-amount=\"" + limite + "%\"" : ""));
    }
    if (c.salta) entrada.push("warp-mouse-to-focus");
    entrada.push(...bandera("regresa", "workspace-auto-back-and-forth"));

    const todo = [bloque("layout", layout.filter(x => x !== "")), bloque("input", entrada)];
    if (hay("esquina") && (c.esquina === "no" || ESQUINAS.indexOf(c.esquina) >= 0))
        todo.push(bloque("gestures", [bloque("hot-corners", [c.esquina === "no" ? "off" : c.esquina])]));
    if (num("zoom")) todo.push(bloque("overview", ["zoom " + Number(c.zoom) / 100]));
    if (hay("pegar")) todo.push(bloque("clipboard", ["disable-primary" + (c.pegar ? " false" : "")]));
    if (hay("ayuda")) todo.push(bloque("hotkey-overlay", ["skip-at-startup" + (c.ayuda ? " false" : "")]));
    // Van despues de las reglas de tu configuracion: mandan sobre ellas.
    if (num("radio")) todo.push(bloque("window-rule", ["geometry-corner-radius " + Number(c.radio), "clip-to-geometry " + (Number(c.radio) > 0)]));
    if (num("opacidad")) todo.push(bloque("window-rule", ["match is-focused=false", "opacity " + Number(c.opacidad) / 100]));
    return todo.filter(x => x !== "").join("\n") + "\n";
}
