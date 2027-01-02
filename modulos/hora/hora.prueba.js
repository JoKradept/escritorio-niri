// node modulos/hora/hora.prueba.js
process.env.TZ = "America/Mexico_City";
const assert = require("assert"), fs = require("fs"), vm = require("vm"), path = require("path");
const h = {};
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "hora.js"), "utf8").replace(".pragma library", ""), h);
const t = (...a) => new Date(...a).getTime(), igual = (a, b, m) => assert.strictEqual(JSON.stringify(a), JSON.stringify(b), m);

// 1 ene 2027 es viernes
igual(h.proxima(7, 0, [], t(2027, 0, 1, 6, 0)), t(2027, 0, 1, 7, 0), "hoy mismo");
igual(h.proxima(7, 0, [], t(2027, 0, 1, 7, 0)), t(2027, 0, 2, 7, 0), "justo a la hora: manana");
igual(h.proxima(7, 0, [1, 2, 3, 4, 5], t(2027, 0, 1, 8, 0)), t(2027, 0, 4, 7, 0), "de viernes a lunes");
igual(h.proxima(7, 0, [5], t(2027, 0, 1, 8, 0)), t(2027, 0, 8, 7, 0), "una semana despues");

const una = { h: 7, m: 0, dias: [], on: true, toca: t(2027, 0, 1, 7, 0) }, diaria = { h: 7, m: 0, dias: [0, 1, 2, 3, 4, 5, 6], on: true, toca: t(2027, 0, 1, 7, 0) };
let r = h.revisar([una, diaria], t(2027, 0, 1, 6, 59));
igual([r.suenan.length, r.perdidas.length], [0, 0], "todavia no");
r = h.revisar([una, diaria], t(2027, 0, 1, 7, 0));
igual([r.suenan.length, r.quedan[0].on, r.quedan[1].on, r.quedan[1].toca], [2, false, true, t(2027, 0, 2, 7, 0)], "suenan, y la diaria pasa a manana");
igual(h.revisar(r.quedan, t(2027, 0, 1, 7, 0)).suenan.length, 0, "no suena dos veces");
r = h.revisar([diaria], t(2027, 0, 3, 9, 0));
igual([r.suenan.length, r.perdidas.length, r.quedan[0].toca], [0, 1, t(2027, 0, 4, 7, 0)], "suspendida dos dias: se avisa una vez");
r = h.revisar([Object.assign({}, una, { on: false }), Object.assign({ pospuesta: true }, una)], t(2027, 0, 1, 7, 1));
igual([r.suenan.length, r.quedan.length], [1, 1], "apagada no suena; la pospuesta se va");

igual(h.cuales([5, 1, 2, 3, 4]), "Lunes a viernes"); igual(h.cuales([0, 1]), "lun, dom"); igual(h.cuales([]), "Una vez");
igual([h.hora(0, 5, true), h.hora(12, 0, true), h.hora(19, 5, false)], ["12:05 a.m.", "12:00 p.m.", "19:05"]);
igual([h.resta(65), h.resta(3600)], ["1:05", "1:00:00"]); igual([h.falta(60000), h.falta(5400000), h.falta(3 * 86400000)], ["en 1 min", "en 1 h 30 min", "en 3 días"]);

igual(new Date(h.mes(2027, 0, true)[0]).getDate(), 28, "enero 2027 empieza en lunes 28 dic"); igual(new Date(h.mes(2027, 0, false)[0]).getDate(), 27, "o en domingo 27");
igual([h.mes(2027, 0, true).length, h.mes(2027, 1, true).length, h.mes(2027, 4, true).length], [35, 28, 42], "solo las semanas que toca");
igual([h.duracion(60), h.duracion(1500), h.duracion(3600)], ["1 minuto", "25 minutos", "1 hora"]);
igual([h.semana(t(2027, 0, 1)), h.semana(t(2027, 0, 4)), h.semana(t(2024, 11, 30))], [53, 1, 1], "semanas ISO");
igual([h.distancia(t(2027, 0, 1), t(2027, 0, 1, 23)), h.distancia(t(2027, 0, 2), t(2027, 0, 1, 23)), h.distancia(t(2026, 11, 30), t(2027, 0, 1, 1))], ["es hoy", "falta 1 día", "hace 2 días"]);

// Una ciudad 9 h adelante: las horas son las de alla.
const base = Date.UTC(2027, 0, 1, 0) / 1000, horas = Array.from({ length: 48 }, (_, i) => base + i * 3600);
const c = h.clima({ utc_offset_seconds: 32400, current: { temperature_2m: 4.6, weather_code: 3, is_day: 0 },
    hourly: { time: horas, temperature_2m: horas.map((_, i) => i), weather_code: horas.map((_, i) => i === 15 ? 61 : 0), is_day: horas.map(() => 1) },
    daily: { time: [base - 32400, base + 54000], weather_code: [0, 61], temperature_2m_min: [1, 2], temperature_2m_max: [9, 8] } }, (base + 12.5 * 3600) * 1000);
igual([c.ahora.g, c.ahora.t, c.horas[0].h, c.horas[1].h, c.horas[1].g, c.llueve, c.dias.length], [5, "Nublado", -1, 23, 14, 0, 2], "clima");
console.log("bien");
