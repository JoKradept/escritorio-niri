.pragma library

// Ecualizador de 10 bandas: los filtros de PipeWire (biquads de la receta de RBJ), su configuracion y cuanto hay que bajar
// todo para que ninguna frecuencia salga mas fuerte que sin el.

const FR = [31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000];
const CURVAS = {
    plano: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], graves: [6, 5, 4, 2, 0, 0, 0, 0, 0, 0], voz: [-3, -2, 0, 2, 4, 4, 3, 1, 0, -1],
    rock: [4, 3, 1, -1, -2, -1, 1, 3, 4, 4], agudos: [0, 0, 0, 0, 0, 1, 2, 4, 5, 6]
};
const Q = 1.41, QO = 0.7;       // una octava por banda; las orillas, de repisa

function limpia(l) { return FR.map((f, i) => { const v = Math.round(Number((l || [])[i])); return v >= -12 && v <= 12 ? v : 0; }); }

// dB que da la banda i, con ganancia g, en la frecuencia f.
function banda(i, g, f, fs) {
    const A = Math.pow(10, g / 40), w = 2 * Math.PI * FR[i] / fs, c = Math.cos(w), s = Math.sin(w), r = 2 * Math.sqrt(A);
    let b, a;
    if (i === 0 || i === 9) {
        const k = s / (2 * QO), m = i === 0 ? 1 : -1;
        b = [A * (A + 1 - m * (A - 1) * c + r * k), m * 2 * A * (A - 1 - m * (A + 1) * c), A * (A + 1 - m * (A - 1) * c - r * k)];
        a = [A + 1 + m * (A - 1) * c + r * k, -m * 2 * (A - 1 + m * (A + 1) * c), A + 1 + m * (A - 1) * c - r * k];
    } else {
        const k = s / (2 * Q);
        b = [1 + k * A, -2 * c, 1 - k * A];
        a = [1 + k / A, -2 * c, 1 - k / A];
    }
    const t = 2 * Math.PI * f / fs;
    const mag = p => Math.pow(p[0] + p[1] * Math.cos(t) + p[2] * Math.cos(2 * t), 2) + Math.pow(p[1] * Math.sin(t) + p[2] * Math.sin(2 * t), 2);
    return 10 * Math.log10(mag(b) / mag(a));
}
function respuesta(l, f) { return l.reduce((n, g, i) => n + (g === 0 ? 0 : banda(i, g, f, 48000)), 0); }
// Lo mas alto de la curva, de 15 Hz a 22 kHz: las bandas vecinas se suman, no basta con la mayor.
function pico(l) {
    let m = 0;
    for (let f = 15; f < 22000; f *= 1.03) m = Math.max(m, respuesta(l, f));
    return m;
}
function bajar(l) { return Math.pow(10, -pico(l) / 20); }
// Para cambiarlo mientras suena (`pw-cli s`). Primero lo que baja todo.
function valores(l) { return "{ params = [ \"pre:Mult\" " + bajar(l).toFixed(5) + " " + l.map((g, i) => "\"b" + i + ":Gain\" " + g.toFixed(1)).join(" ") + " ] }"; }

// `filter.smart`: WirePlumber lo pone entre las apps y la salida predeterminada, que sigue siendo la misma y con su volumen.
function conf(l) {
    const nodos = ["{ type = builtin name = pre label = linear control = { Mult = " + bajar(l).toFixed(5) + " Add = 0.0 } }"]
        .concat(l.map((g, i) => "{ type = builtin name = b" + i + " label = " + (i === 0 ? "bq_lowshelf" : i === 9 ? "bq_highshelf" : "bq_peaking") + " control = { Freq = " + FR[i] + " Q = " + (i === 0 || i === 9 ? QO : Q) + " Gain = " + g.toFixed(1) + " } }"));
    const unen = l.map((g, i) => "{ output = \"" + (i === 0 ? "pre" : "b" + (i - 1)) + ":Out\" input = \"b" + i + ":In\" }");
    return `context.properties = { log.level = 1 }
context.spa-libs = { audio.convert.* = audioconvert/libspa-audioconvert support.* = support/libspa-support }
context.modules = [
  { name = libpipewire-module-rt flags = [ ifexists nofail ] }
  { name = libpipewire-module-protocol-native } { name = libpipewire-module-client-node } { name = libpipewire-module-adapter }
  { name = libpipewire-module-filter-chain args = {
    node.description = "Ecualizador" media.name = "Ecualizador" audio.channels = 2 audio.position = [ FL FR ]
    filter.graph = { nodes = [ ${nodos.join("\n")} ] links = [ ${unen.join(" ")} ] inputs = [ "pre:In" ] outputs = [ "b9:Out" ] }
    capture.props = { node.name = escritorio-eq media.class = Audio/Sink filter.smart = true filter.smart.name = escritorio-eq priority.session = 0 state.restore-props = false }
    playback.props = { node.name = escritorio-eq-salida node.passive = true state.restore-props = false }
  } }
]
`;
}
