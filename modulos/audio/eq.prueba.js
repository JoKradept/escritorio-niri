// node eq.prueba.js
const fs = require("fs"), E = {};
new Function("E", fs.readFileSync(__dirname + "/eq.js", "utf8").replace(".pragma library", "") + "\nObject.assign(E, { FR, CURVAS, limpia, respuesta, pico, bajar, conf, valores });")(E);
const ok = (c, t) => { if (!c) { console.error("MAL: " + t); process.exit(1); } };
const cerca = (a, b, t) => ok(Math.abs(a - b) < 0.35, t + ": " + a + " y no " + b);
const una = (i, g) => E.FR.map((f, k) => k === i ? g : 0);
cerca(E.respuesta(una(5, 6), 1000), 6, "el centro da su ganancia");
cerca(E.respuesta(una(0, 6), 5), 6, "repisa baja"); cerca(E.respuesta(una(0, 6), 2000), 0, "la baja no toca arriba");
cerca(E.respuesta(una(9, -6), 23500), -6, "repisa alta"); cerca(E.respuesta(una(9, 6), 500), 0, "la alta no toca abajo");
ok(E.pico(una(3, 0)) === 0 && E.bajar(E.CURVAS.plano) === 1, "plano no cambia nada");
ok(E.bajar(una(3, -12)) === 1, "bajar una banda no sube lo demas");
for (const l of [...Object.values(E.CURVAS), E.FR.map(() => 12), [12, 12, -12, 12, 12, 12, 12, -12, 12, 12]])
    for (let f = 10; f < 23000; f *= 1.01) ok(E.respuesta(l, f) + 20 * Math.log10(E.bajar(l)) < 0.1, "sube en " + f + " Hz: " + l);
ok(JSON.stringify(E.limpia(["x", 99, 3.4, null])) === "[0,0,3,0,0,0,0,0,0,0]", "limpia");
if (process.argv[2]) console.log(process.argv[2] === "conf" ? E.conf(E.CURVAS[process.argv[3]]) : E.valores(E.CURVAS[process.argv[3]])); else console.log("bien");
if (process.argv[2] === "valores") console.error([63, 1000, 8000].map(f => f + " Hz " + (E.respuesta(E.CURVAS[process.argv[3]], f) - E.pico(E.CURVAS[process.argv[3]])).toFixed(1)).join("  "), "(calculado)");
