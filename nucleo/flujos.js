.pragma library

// Nombres y grupos de las aplicaciones con sonido (Flujos y NombreApp).

// Apps de Rust (cpal) se presentan como "cpal-pulseaudio-<pid>": devuelve el pid para
// buscar el nombre real del programa en /proc. Si no, "".
function pidAnonimo(n) {
    const m = /^cpal-\w+-(\d+)$/.exec(((n && n.properties) || {})["application.name"] || "");
    return m ? m[1] : "";
}

function nombre(n) {
    if (!n) return "";
    // "PipeWire ALSA [osu!]" -> "osu!"   "Mi Tel (codec aptX)" -> "Mi Tel"
    return ((n.properties || {})["application.name"] || n.description || n.name || "")
        .replace(/^PipeWire ALSA \[(.+)\]$/, "$1").replace(/ \(codec [^)]*\)$/i, "");
}

// Junta los flujos de una misma app (un navegador abre uno por pestana): una perilla por app.
// Primero las que estan sonando; `antes` (claves ya en pantalla) conserva su lugar para que
// nada se mueva debajo del raton.
function porApp(nodos, sonando, antes) {
    const grupos = {};
    for (const n of nodos) {
        const clave = nombre(n);
        if (!grupos[clave]) grupos[clave] = { clave: clave, nodos: [], suena: false };
        grupos[clave].nodos.push(n);
        if (sonando.includes(n.id)) grupos[clave].suena = true;
    }
    const lugar = g => { const i = antes.indexOf(g.clave); return i < 0 ? 1000 + (g.suena ? 0 : 1) : i; };
    return Object.values(grupos).sort((a, b) => lugar(a) - lugar(b) || a.clave.localeCompare(b.clave));
}
