.pragma library

// Cuentas del panel de la hora: alarmas, calendario y clima. Sin nada de Qt, para probarlas con node (hora.prueba.js).

const DIA = 86400000;
const TARDE = 600000;       // una alarma que se paso por mas de 10 min (laptop suspendida) ya no suena: solo avisa
const DIAS = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"];
const MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];

// ms de la siguiente vez, despues de `desde`. dias: [0..6], domingo es 0; vacio: una sola vez.
function proxima(h, m, dias, desde) {
    const d = new Date(desde);
    for (let i = 0; i < 9; i++) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() + i, h, m);
        if (t.getTime() > desde && (!dias.length || dias.includes(t.getDay()))) return t.getTime();
    }
    return 0;
}
// Las que ya tocan. Devuelve { suenan, perdidas, quedan }: `quedan` es la lista nueva.
function revisar(alarmas, ahora) {
    const suenan = [], perdidas = [], quedan = [];
    for (const a of alarmas) {
        if (!a.on || a.toca > ahora) { quedan.push(a); continue; }
        (ahora - a.toca < TARDE ? suenan : perdidas).push(a);
        if (a.pospuesta) continue;
        quedan.push(a.dias.length ? Object.assign({}, a, { toca: proxima(a.h, a.m, a.dias, ahora) }) : Object.assign({}, a, { on: false }));
    }
    return { suenan: suenan, perdidas: perdidas, quedan: quedan };
}
function dos(n) { return String(n).padStart(2, "0"); }
function hora(h, m, doce) { return doce ? (h % 12 || 12) + ":" + dos(m) + (h < 12 ? " a.m." : " p.m.") : dos(h) + ":" + dos(m); }
function resta(s) { return (s >= 3600 ? Math.floor(s / 3600) + ":" + dos(Math.floor(s / 60) % 60) : Math.floor(s / 60)) + ":" + dos(s % 60); }
function duracion(s) { const m = Math.round(s / 60); return m % 60 === 0 && m > 0 ? m / 60 + (m === 60 ? " hora" : " horas") : m + (m === 1 ? " minuto" : " minutos"); }
function falta(ms) {
    const m = Math.max(1, Math.round(ms / 60000)), h = Math.floor(m / 60), d = Math.floor(h / 24);
    return d > 0 ? "en " + d + (d === 1 ? " día" : " días") : h > 0 ? "en " + h + " h" + (m % 60 ? " " + m % 60 + " min" : "") : "en " + m + " min";
}
function cuales(dias) {
    const d = dias.slice().sort().join("");
    return d === "" ? "Una vez" : d === "0123456" ? "Todos los días" : d === "12345" ? "Lunes a viernes" : d === "06" ? "Fin de semana"
         : dias.slice().sort((a, b) => (a + 6) % 7 - (b + 6) % 7).map(x => DIAS[x].slice(0, 3)).join(", ");
}

// Las semanas que toca un mes (35 dias, o 42, o 28): ms de cada dia, a medianoche.
function mes(a, m, lunes) {
    const hueco = (new Date(a, m, 1).getDay() + (lunes ? 6 : 0)) % 7, l = [];
    const n = Math.ceil((hueco + new Date(a, m + 1, 0).getDate()) / 7) * 7;
    for (let i = 0; i < n; i++) l.push(new Date(a, m, 1 - hueco + i).getTime());
    return l;
}
// La semana ISO: la 1 es la del primer jueves.
function semana(ms) {
    const d = new Date(ms), j = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7);
    return 1 + Math.floor(Math.round((j - new Date(j.getFullYear(), 0, 1)) / DIA) / 7);
}
function largo(ms, conAnio) { const d = new Date(ms); return DIAS[d.getDay()] + " " + d.getDate() + " de " + MESES[d.getMonth()] + (conAnio ? " de " + d.getFullYear() : ""); }
function distancia(ms, ahora) {
    const h = new Date(ahora), n = Math.round((ms - new Date(h.getFullYear(), h.getMonth(), h.getDate()).getTime()) / DIA), c = Math.abs(n) === 1 ? " día" : " días";
    return n === 0 ? "es hoy" : n > 0 ? (n === 1 ? "falta " : "faltan ") + n + c : "hace " + -n + c;
}

// Codigos WMO de Open-Meteo.
function cielo(c, dia) {
    return c === 0 ? { i: dia ? "󰖙" : "󰖔", t: "Despejado" } : c <= 2 ? { i: dia ? "󰖕" : "󰼱", t: "Medio nublado" } : c === 3 ? { i: "󰖐", t: "Nublado" }
         : c <= 48 ? { i: "󰖑", t: "Niebla" } : c <= 57 ? { i: "󰖗", t: "Llovizna" } : c <= 67 ? { i: c === 65 || c === 67 ? "󰖖" : "󰖗", t: "Lluvia" } : c <= 77 ? { i: "󰖘", t: "Nieve" }
         : c <= 82 ? { i: "󰖖", t: "Chubascos" } : c <= 86 ? { i: "󰖘", t: "Nevadas" } : { i: "󰖓", t: "Tormenta" };
}
// Lo que se ve, desde la respuesta de Open-Meteo (con timeformat=unixtime). `corre`: segundos de la zona de la ciudad.
function clima(r, ahora) {
    const s = ahora / 1000, H = r.hourly, D = r.daily, corre = r.utc_offset_seconds;
    const ciudad = t => new Date((t + corre) * 1000);
    const i = Math.max(0, H.time.findIndex(t => t > s) - 1);
    const horas = [0, 2, 4, 6, 8, 10].map(n => i + n).filter(k => k < H.time.length)
        .map((k, n) => ({ h: n === 0 ? -1 : ciudad(H.time[k]).getUTCHours(), g: Math.round(n === 0 ? r.current.temperature_2m : H.temperature_2m[k]),
                          i: n === 0 ? cielo(r.current.weather_code, r.current.is_day === 1).i : cielo(H.weather_code[k], H.is_day[k] === 1).i }));
    const moja = c => c >= 51 && c <= 67 || c >= 80 && c <= 82 || c >= 95;
    let llueve = -1;
    if (!moja(r.current.weather_code)) for (let k = i + 1; k < Math.min(H.time.length, i + 13); k++) if (moja(H.weather_code[k])) { llueve = ciudad(H.time[k]).getUTCHours(); break; }
    const hoy = ciudad(s).toISOString().slice(0, 10);
    const dias = D.time.map((t, k) => ({ t: t, d: ciudad(t).getUTCDay(), i: cielo(D.weather_code[k], true).i, min: Math.round(D.temperature_2m_min[k]), max: Math.round(D.temperature_2m_max[k]) }))
        .filter(x => ciudad(x.t).toISOString().slice(0, 10) >= hoy);
    return { ahora: Object.assign({ g: Math.round(r.current.temperature_2m) }, cielo(r.current.weather_code, r.current.is_day === 1)), horas: horas, llueve: llueve, dias: dias,
             min: Math.min(...dias.map(d => d.min)), max: Math.max(...dias.map(d => d.max)) };
}
