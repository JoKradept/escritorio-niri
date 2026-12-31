.pragma library

function esEntrada(n) { return !n.isSink && !n.isStream; }

// Apps de Rust (cpal) se presentan como "cpal-pulseaudio-<pid>": devuelve el pid para
// buscar el nombre real del programa en /proc. Si no, "".
function pidAnonimo(n) {
    const m = /^cpal-\w+-(\d+)$/.exec(((n && n.properties) || {})["application.name"] || "");
    return m ? m[1] : "";
}

// Nombre legible de un dispositivo o de una app.
function nombre(n) {
    if (!n) return "";
    if (n.isStream) {
        const p = n.properties || {};
        // "PipeWire ALSA [osu!]" -> "osu!"
        return (p["application.name"] || n.description || n.name || "").replace(/^PipeWire ALSA \[(.+)\]$/, "$1");
    }
    const nombreNodo = n.name || "";
    let d = n.description || n.nickname || nombreNodo;
    if (/hdmi/i.test(nombreNodo)) return "Bocinas del monitor (HDMI)";
    if (/^Built-in Audio/i.test(d)) return esEntrada(n) ? "Micrófono de la laptop" : "Bocinas de la laptop";
    return d.replace(/\s+(Analog|Digital)\s+(Stereo|Surround.*)(\s*\(.*\))?$/i, "")
            .replace(/\s+Mono(-fallback)?$/i, "");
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

// Tipo de conexion, para la segunda linea.
function detalle(n) {
    if (!n) return "";
    if (n.isStream) {
        const p = n.properties || {};
        return p["media.name"] || "";
    }
    const nombreNodo = n.name || "";
    if (nombreNodo.includes("bluez")) return "Bluetooth";
    if (nombreNodo.includes(".usb-")) return "USB";
    if (/hdmi/i.test(nombreNodo)) return "HDMI / DisplayPort";
    if (!nombreNodo.startsWith("alsa_")) return "Virtual";
    return "Integrado";
}

function icono(n) {
    if (!n) return "󰓃";
    const texto = ((n.name || "") + " " + (n.description || "")).toLowerCase();
    if (texto.includes("bluez")) return "󰂯";
    if (/headset|headphone|aud[ií]fono/.test(texto)) return "󰋋";
    if (esEntrada(n)) return "󰍬";
    if (texto.includes("hdmi")) return "󰍹";
    return "󰓃";
}

function iconoVolumen(volumen, silenciado, entrada) {
    if (entrada) return silenciado ? "󰍭" : "󰍬";
    if (silenciado || volumen < 0.01) return "󰝟";
    if (volumen < 0.34) return "󰕿";
    if (volumen < 0.67) return "󰖀";
    return "󰕾";
}

// Codigo corto bajo el icono, como los mods de osu! ("USB", "HDMI", "BT", "INT").
function codigo(n) {
    const d = detalle(n);
    if (d === "Bluetooth") return "BT";
    if (d === "USB") return "USB";
    if (d.startsWith("HDMI")) return "HDMI";
    if (d === "Virtual") return "VIRT";
    return "INT";
}
