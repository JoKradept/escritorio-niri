// node prueba_kdl.js      revisa el generador y que niri acepte lo que arma
const fs = require("fs"), assert = require("assert"), { execFileSync } = require("child_process");
const K = new Function(fs.readFileSync(__dirname + "/kdl.js", "utf8").replace(".pragma library", "") + "return { generar, xkbBase, lista, opcionDe };")();
const base = { "input.keyboard.numlock": [true], "input.touchpad.tap": [true], "input.touchpad.natural-scroll": [true],
    "input.touchpad.accel-profile": ["flat"], "input.touchpad.scroll-factor": [true], "input.touchpad.scroll-factor.vertical": [2] };
const sis = { layout: "us", options: "terminate:ctrl_alt_bksp,grp:alts_toggle" };
assert.strictEqual(K.generar({}, base, sis), "");
const t = K.generar({ "teclado.distribuciones": [{ d: "us", v: "" }, { d: "latam", v: "" }], "teclado.cambio": "grp:win_space_toggle",
    "teclado.mayus": "caps:escape", "teclado.bloqNum": false, "teclado.ritmo": 40, "touchpad.tap": false, "touchpad.drag": false,
    "touchpad.dwt": true, "raton.accel-speed": -0.5, "tableta.area": 50, "tableta.destino": "DP-1", "tactil.destino": 'a"b' }, base, sis);
assert(t.includes('layout "us,latam"') && t.includes('options "terminate:ctrl_alt_bksp,grp:win_space_toggle,caps:escape"'), t);
assert(t.includes("numlock false") && !/\n +tap\n/.test(t) && t.includes("drag false") && t.includes("scroll-factor vertical=2\n"), t);
assert(t.includes("calibration-matrix 2.0 0.0 -0.5 0.0 2.0 -0.5") && t.includes('map-to-output "a\\"b"'), t);
assert(!t.includes("variant"), t);
fs.writeFileSync("/tmp/prueba-entrada-" + process.pid + ".kdl", t);
try { execFileSync("/usr/bin/niri", ["validate", "-c", "/tmp/prueba-entrada-" + process.pid + ".kdl"], { stdio: "pipe" }); }
finally { fs.unlinkSync("/tmp/prueba-entrada-" + process.pid + ".kdl"); }
console.log("bien");
