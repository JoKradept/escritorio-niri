.pragma library

// Cuentas y conversiones del buscador, sin eval. calcular(texto) devuelve null si no es una cuenta,
// o { texto: "1,235.5 in", copia: "1235.5" }.

// [dimension, factor a la unidad base, simbolo]
const UNIDADES = {};
function unidad(dimension, factor, nombres) {
    const lista = nombres.split(" ");
    for (const n of lista) UNIDADES[n] = [dimension, factor, lista[0]];
}
unidad("largo", 0.001, "mm milimetro milimetros");
unidad("largo", 0.01, "cm centimetro centimetros");
unidad("largo", 1, "m metro metros");
unidad("largo", 1000, "km kilometro kilometros");
unidad("largo", 0.0254, "in pulgada pulgadas inch inches");
unidad("largo", 0.3048, "ft pie pies foot feet");
unidad("largo", 0.9144, "yd yarda yardas");
unidad("largo", 1609.344, "mi milla millas mile miles");
unidad("peso", 0.001, "mg miligramo miligramos");
unidad("peso", 1, "g gr gramo gramos");
unidad("peso", 1000, "kg kilo kilos kilogramo kilogramos");
unidad("peso", 453.59237, "lb lbs libra libras");
unidad("peso", 28.349523125, "oz onza onzas");
unidad("volumen", 0.001, "ml mililitro mililitros");
unidad("volumen", 1, "l litro litros");
unidad("volumen", 3.785411784, "gal galon galones gallon gallons");
unidad("temperatura", 0, "°C c °c celsius");
unidad("temperatura", 0, "°F f °f fahrenheit");
unidad("temperatura", 0, "K k kelvin");
unidad("velocidad", 1, "km/h kmh kph");
unidad("velocidad", 1.609344, "mph mi/h");
unidad("velocidad", 3.6, "m/s");
unidad("datos", 1e3, "KB kb");
unidad("datos", 1e6, "MB mb");
unidad("datos", 1e9, "GB gb");
unidad("datos", 1e12, "TB tb");
unidad("datos", 1024, "KiB kib");
unidad("datos", 1048576, "MiB mib");
unidad("datos", 1073741824, "GiB gib");
unidad("datos", 1099511627776, "TiB tib");
// Los simbolos con mayusculas se escriben en minusculas.
for (const n in UNIDADES) UNIDADES[n.toLowerCase()] = UNIDADES[n];

// Descenso recursivo. Devuelve { v, ops }: `ops` cuenta operaciones (un numero solo no es cuenta).
function evaluar(texto) {
    // Con grupos de tres la coma separa miles; si no, es decimal.
    const fichas = texto.match(/[1-9]\d{0,2}(?:,\d{3})+(?![\d,])(?:\.\d+)?|\d+(?:[.,]\d+)?|\.\d+|sqrt|raiz|de\b|of\b|[-+*\/^()%]|\S/g);
    if (!fichas || fichas.length > 100) return null;
    let i = 0, ops = 0;
    const toma = f => fichas[i] === f && (i++, true);
    function primario() {
        const f = fichas[i++];
        if (f === "(") { const v = suma(); return toma(")") ? v : NaN; }
        if (f === "sqrt" || f === "raiz") { ops++; return toma("(") ? (i--, Math.sqrt(primario())) : NaN; }
        if (!/^[\d.]/.test(f ?? "")) return NaN;
        return Number(/^[1-9]\d{0,2}(,\d{3})+(\.|$)/.test(f) ? f.replace(/,/g, "") : f.replace(",", "."));
    }
    let porciento = false;       // lo ultimo leido fue "N%" solo: en una suma es N% de lo anterior
    function potencia() {
        let v = primario();
        porciento = false;
        if (toma("%")) {
            v /= 100;
            ops++;
            if (toma("de") || toma("of")) return v * signo();
            porciento = true;
        }
        if (toma("^")) { ops++; v = Math.pow(v, signo()); porciento = false; }
        return v;
    }
    function signo() { return toma("-") ? -signo() : toma("+") ? signo() : potencia(); }
    function producto() {
        let v = signo();
        for (;;) {
            if (toma("*")) v *= signo();
            else if (toma("/")) v /= signo();
            else return v;
            ops++;
            porciento = false;
        }
    }
    function suma() {
        let v = producto();
        for (;;) {
            const s = toma("+") ? 1 : toma("-") ? -1 : 0;
            if (!s) return v;
            const b = producto();
            v += s * (porciento ? v * b : b);
            ops++;
            porciento = false;
        }
    }
    const v = suma();
    return i === fichas.length && isFinite(v) ? { v: v, ops: ops } : null;
}

function convertir(v, de, a) {
    if (de[0] !== "temperatura") return v * de[1] / a[1];
    const c = de[2] === "°F" ? (v - 32) / 1.8 : de[2] === "K" ? v - 273.15 : v;
    return a[2] === "°F" ? c * 1.8 + 32 : a[2] === "K" ? c + 273.15 : c;
}

// Miles con coma y punto decimal (es-MX); sin separar para copiar.
function resultado(n, simbolo) {
    const copia = String(n === 0 ? 0 : n);
    const p = copia.split(".");
    if (!copia.includes("e")) p[0] = p[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    return { texto: p.join(".") + (simbolo ? " " + simbolo : ""), copia: copia };
}

function calcular(texto) {
    const t = (texto || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/×/g, "*").replace(/÷/g, "/")
        .replace(/([\d)])\s*x\s*(?=[\d(.])/g, "$1*").trim();
    if (t.length > 200 || !/\d/.test(t)) return null;
    const m = t.match(/^(.*?[\d)%])\s*([a-z°][a-z°\/]*)\s+(?:en|a|in|to)\s+([a-z°][a-z°\/]*)$/);
    if (m) {
        const de = UNIDADES[m[2]], a = UNIDADES[m[3]], x = evaluar(m[1]);
        if (!de || !a || de[0] !== a[0] || !x) return null;
        const r = convertir(x.v, de, a);
        // Medidas: dos decimales bastan; las muy chicas, tres cifras.
        return isFinite(r) ? resultado(Number(Math.abs(r) >= 1 ? r.toFixed(2) : r.toPrecision(3)), a[2]) : null;
    }
    const x = evaluar(t);
    return x && x.ops > 0 ? resultado(Number.isSafeInteger(x.v) ? x.v : Number(x.v.toPrecision(15)), "") : null;
}
