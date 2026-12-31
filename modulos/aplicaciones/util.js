.pragma library

// Categorias de freedesktop -> las del menu. Gana la primera que coincida.
const CATEGORIAS = [
    { nombre: "Juegos",      tono: "rosa",     claves: ["Game"] },
    { nombre: "Desarrollo",  tono: "lima",     claves: ["Development", "IDE", "TerminalEmulator"] },
    { nombre: "Internet",    tono: "azul",     claves: ["Network", "WebBrowser", "InstantMessaging", "Chat"] },
    { nombre: "Multimedia",  tono: "naranja",  claves: ["AudioVideo", "Audio", "Video", "Player"] },
    { nombre: "Gráficos",    tono: "amarillo", claves: ["Graphics", "Photography"] },
    { nombre: "Oficina",     tono: "exito",    claves: ["Office", "Education", "Science"] },
    { nombre: "Sistema",     tono: "rojo",     claves: ["System", "Settings"] },
    { nombre: "Utilidades",  tono: "acento",   claves: ["Utility"] }
];
const OTRAS = { nombre: "Otras", tono: "aviso", claves: [] };

function categoria(lista) {
    for (const c of CATEGORIAS)
        for (const k of c.claves) if (lista.includes(k)) return c;
    return OTRAS;
}

// Para buscar en espanol aunque el programa solo se describa en ingles.
const PALABRAS = {
    WebBrowser: "navegador web internet", TerminalEmulator: "terminal consola", TextEditor: "editor texto notas",
    FileManager: "archivos carpetas explorador", Game: "juego", Audio: "musica sonido", Video: "video pelicula",
    Player: "reproductor", Graphics: "imagen dibujo", Photography: "foto", WordProcessor: "documento word texto",
    Spreadsheet: "hoja calculo excel", Presentation: "presentacion diapositivas powerpoint", Settings: "ajustes configuracion",
    Printing: "impresora imprimir", Monitor: "monitor procesos rendimiento", InstantMessaging: "chat mensajes",
    Email: "correo", Calculator: "calculadora", Development: "programar codigo", Viewer: "visor", FileTransfer: "descargas"
};
function sinonimos(lista) { return lista.map(k => PALABRAS[k] ?? "").join(" ") + " " + categoria(lista).nombre; }

// Minusculas y sin acentos.
function plano(t) { return (t || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }

// Que tan bien coincide `busca` (ya plano) con una aplicacion; 0 = no coincide.
function puntaje(busca, app) {
    if (busca === "") return 1;
    const n = plano(app.nombre);
    if (n === busca) return 100;
    if (n.startsWith(busca)) return 80;
    if (n.split(/[\s\-_.]+/).some(p => p.startsWith(busca))) return 65;
    if (n.includes(busca)) return 50;
    if (app.extra.split(/[\s;,.\-_]+/).some(p => p.startsWith(busca))) return 30;
    // Letras en orden dentro del nombre: "lbw" -> LibreWolf. Con una o dos daria de todo.
    if (busca.length >= 3) {
        // Mejor mientras mas juntas al principio.
        let i = 0, fin = 0;
        for (let j = 0; j < n.length && i < busca.length; j++) if (n[j] === busca[i]) { i++; fin = j + 1; }
        if (i === busca.length) return 10 + 5 * busca.length / fin;
    }
    // Varias palabras: todas deben coincidir en algun lado.
    const palabras = busca.split(/\s+/).filter(p => p);
    if (palabras.length > 1 && palabras.every(p => (n + " " + app.extra).includes(p))) return 25;
    return 0;
}

function comparar(orden, a, b) {
    if (orden === "usos" && a.usos !== b.usos) return b.usos - a.usos;
    if (orden === "reciente" && a.ultimo !== b.ultimo) return b.ultimo - a.ultimo;
    return plano(a.nombre).localeCompare(plano(b.nombre));
}

function letra(app) {
    const c = plano(app.nombre).charAt(0).toUpperCase();
    return c >= "A" && c <= "Z" ? c : "#";
}

// Todos los renglones del carrusel, con los grupos desplegados: aplicaciones y, si se agrupa
// ("categoria" o "letra"), encabezados. `de`: grupo al que pertenece; `n`: su lugar en el.
// Al buscar no se agrupa: primero va la que mejor coincide.
// `pasa`: funcion extra que decide si una aplicacion entra (favoritas, rango de usos...).
function filas(apps, texto, orden, agrupar, categoria, pasa) {
    const busca = plano(texto).trim();
    const van = [];
    for (const a of apps) {
        if (categoria !== "" && a.categoria !== categoria) continue;
        if (pasa && !pasa(a)) continue;
        const p = puntaje(busca, a);
        if (p > 0) van.push({ a: a, p: p });
    }
    van.sort((x, y) => y.p - x.p || comparar(orden, x.a, y.a));
    if ((agrupar !== "categoria" && agrupar !== "letra") || busca !== "")
        return van.map((v, i) => ({ clave: v.a.id, grupo: "", de: "", n: i, app: v.a }));
    const porLetra = agrupar === "letra";
    const grupos = porLetra ? [...new Set(van.map(v => letra(v.a)))].sort().map(l => ({ nombre: l, tono: "azul" }))
                            : CATEGORIAS.concat([OTRAS]);
    const sale = [];
    for (const g of grupos) {
        const suyas = van.filter(v => (porLetra ? letra(v.a) : v.a.categoria) === g.nombre);
        if (!suyas.length) continue;
        sale.push({ clave: "grupo:" + g.nombre, grupo: g.nombre, de: "", n: 0, tono: g.tono, cuantas: suyas.length, app: null });
        suyas.forEach((v, i) => sale.push({ clave: v.a.id, grupo: "", de: g.nombre, n: i, app: v.a }));
    }
    return sale;
}

// Curva del carrusel de osu!: circulo de radio 3 (en medias alturas). 0 al centro.
function curva(centroY, alto) {
    const medio = alto / 2, d = Math.abs(1 - centroY / medio);
    return (3 - Math.sqrt(Math.max(0, 9 - d * d))) * medio;
}

// "hace 3 h", como las fechas chicas de la clasificacion.
function hace(ms, ahora) {
    if (!ms) return "nunca";
    const s = Math.max(0, (ahora - ms) / 1000);
    if (s < 60) return "ahora";
    if (s < 3600) return Math.floor(s / 60) + " min";
    if (s < 86400) return Math.floor(s / 3600) + " h";
    if (s < 86400 * 60) return Math.floor(s / 86400) + " d";
    return Math.floor(s / 86400 / 30) + " meses";
}
function duracion(s) {
    const dos = n => String(n).padStart(2, "0");
    return s < 3600 ? Math.floor(s / 60) + ":" + dos(Math.floor(s % 60)) : s < 86400 ? Math.floor(s / 3600) + " h " + dos(Math.floor(s / 60) % 60) : Math.floor(s / 86400) + " d " + Math.floor(s / 3600) % 24 + " h";
}
function memoria(mb) { return mb >= 1000 ? (mb / 1024).toFixed(1).replace(".", ",") + " GB" : mb + " MB"; }
function velocidad(b) { return b >= 1e6 ? (b / 1e6).toFixed(1).replace(".", ",") + " MB/s" : Math.round(b / 1e3) + " kB/s"; }
