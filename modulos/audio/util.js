.pragma library

function esEntrada(n) { return !n.isSink && !n.isStream; }

// Nombre legible de un dispositivo.
function nombre(n) {
    if (!n) return "";
    const nombreNodo = n.name || "";
    let d = n.description || n.nickname || nombreNodo;
    if (/hdmi/i.test(nombreNodo)) return "Bocinas del monitor (HDMI)";
    if (/^Built-in Audio/i.test(d)) return esEntrada(n) ? "Micrófono de la laptop" : "Bocinas de la laptop";
    return d.replace(/\s+(Analog|Digital)\s+(Stereo|Surround.*)(\s*\(.*\))?$/i, "")
            .replace(/\s+Mono(-fallback)?$/i, "");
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
