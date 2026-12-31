.pragma library

// Nombre legible: quita la serie del final ("0x000F69B5", "000000000000", "Unknown").
function nombre(p) {
    if (!p) return "";
    if (p.laptop) return "Pantalla de la laptop";
    const partes = p.id.split(" ");
    const ultima = partes[partes.length - 1];
    if (partes.length > 1 && /^(0x[0-9a-f]+|0+|unknown)$/i.test(ultima)) partes.pop();
    return partes.join(" ");
}

// "1920x1080@164.999" -> { res: "1920x1080", hz: 164.999 }
function partir(modo) {
    const [res, hz] = modo.split("@");
    return { res: res, hz: parseFloat(hz) };
}

function textoHz(hz) {
    return (Math.abs(hz - Math.round(hz)) < 0.02 ? Math.round(hz) : hz.toFixed(2)) + " Hz";
}

function textoRes(res) {
    return res.replace("x", " × ");
}

// Resoluciones distintas, de mayor a menor.
function resoluciones(p) {
    const vistas = [];
    for (const m of p.modos) {
        const r = partir(m).res;
        if (!vistas.includes(r)) vistas.push(r);
    }
    const area = r => { const [w, h] = r.split("x").map(Number); return w * h; };
    vistas.sort((a, b) => area(b) - area(a));
    return vistas.map(r => ({ valor: r, texto: textoRes(r) }));
}

// Frecuencias disponibles para una resolucion, de mayor a menor.
function frecuencias(p, res) {
    return p.modos
        .filter(m => partir(m).res === res)
        .sort((a, b) => partir(b).hz - partir(a).hz)
        .map(m => ({ valor: m, texto: textoHz(partir(m).hz) }));
}

// Transformacion de niri ("Normal", "_90", "Flipped90"...) -> valor del servicio.
function rotacion(geo) {
    if (!geo) return "normal";
    const t = String(geo.transform).toLowerCase().replace("_", "");
    if (t === "normal") return "normal";
    if (t.startsWith("flipped")) return t === "flipped" ? "flipped" : "flipped-" + t.slice(7);
    return t;
}

// Acomoda (x, y) pegado a los bordes de las demas pantallas si queda cerca.
function imantar(x, y, w, h, otras, umbral) {
    let mejorX = x, distX = umbral, mejorY = y, distY = umbral;
    for (const o of otras) {
        const g = o.geometria;
        for (const cx of [g.x - w, g.x + g.width, g.x, g.x + g.width - w]) {
            if (Math.abs(cx - x) < distX) { distX = Math.abs(cx - x); mejorX = cx; }
        }
        for (const cy of [g.y - h, g.y + g.height, g.y, g.y + g.height - h]) {
            if (Math.abs(cy - y) < distY) { distY = Math.abs(cy - y); mejorY = cy; }
        }
    }
    return { x: Math.round(mejorX), y: Math.round(mejorY) };
}
