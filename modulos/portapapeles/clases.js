.pragma library

// Como se muestra cada clase de cosa copiada.
const CLASES = {
    texto:  { nombre: "Texto",   varias: "Texto",    icono: "󰦨", tono: "lima" },
    enlace: { nombre: "Enlace",  varias: "Enlaces",  icono: "󰌷", tono: "azul" },
    markdown: { nombre: "Markdown", varias: "Markdown", icono: "󰍔", tono: "amarillo" },
    codigo: { nombre: "Código",  varias: "Código",   icono: "󰅩", tono: "morado" },
    json:   { nombre: "JSON",    varias: "JSON",     icono: "󰘦", tono: "naranja" },
    csv:    { nombre: "Tabla",   varias: "Tablas",   icono: "󰓫", tono: "lima" },
    html:   { nombre: "HTML",    varias: "HTML",     icono: "󰌝", tono: "rojo" },
    svg:    { nombre: "SVG",     varias: "SVG",      icono: "󰜡", tono: "rosa" },
    color:  { nombre: "Color",   varias: "Colores",  icono: "󰏘", tono: "naranja" },
    imagen: { nombre: "Imagen",  varias: "Imágenes", icono: "󰋩", tono: "rosa" }
};
function de(cosa) { return CLASES[cosa.clase] || CLASES.texto; }

// Para dibujar un Markdown sin peligro: ni HTML ni imagenes, que se bajarian de internet solo por verlo. Los
// enlaces quedan en negrita: Qt los pinta en azul oscuro, ilegible aqui, y no deja cambiarlo. \u200B es un
// espacio de ancho cero: corta la sintaxis sin que se note. Solo es para verlo; se copia el original.
function seguro(t) {
    return t.replace(/!+\[/g, "[").replace(/<(?=[a-zA-Z\/!?])/g, "<\u200B").replace(/^(\s*\[[^\]\n]+\]):/gm, "$1\u200B:")
        .replace(/\b(http|ftp|www|mailto)(?=s?:|\.)/gi, "$1\u200B").replace(/@/g, "@\u200B")
        .split(/(```[\s\S]*?(?:```|$)|`[^`\n]*`)/)
        .map((x, i) => i % 2 ? x : x.replace(/\[([^\[\]\n]+)\]\([^)\n]*\)/g, "**$1**")).join("");
}

// Las pestanas de un texto: como se puede dibujar segun lo que es. La primera que se ve es formaDe().
function formas(c) {
    const f = c.clase === "json" ? ["json"] : c.clase === "svg" ? ["codigo", "svg"] : c.clase === "csv" ? ["csv"] : c.clase === "html" ? ["codigo", "html"] : ["texto", "markdown", "codigo"].includes(c.clase) ? ["markdown", "codigo"] : [];
    return f.length ? ["texto", ...f].map(v => ({ valor: v, texto: CLASES[v].nombre })) : [];
}
function formaDe(c) { return ["markdown", "codigo", "json", "svg", "csv", "html"].includes(c.clase) ? c.clase : "texto"; }

// Codigo con colores, sin saber el lenguaje: comentarios, textos, numeros, palabras clave y funciones comunes a
// casi todos. Todo lo copiado sale escapado: aqui no entra HTML ajeno.
const COLORES = { comentario: "#8f9ca3", cadena: "#b3ff66", clave: "#66ccff", numero: "#ff9966", palabra: "#ff66ab", funcion: "#ffd966" };
const PALABRAS = new Set(("import from def class function const let var if elif else for while do done then fi case esac switch return in of not and or is new "
    + "try catch except finally raise throw async await yield with as pass break continue lambda public private protected static final void int float double char "
    + "bool boolean string struct enum interface type impl trait fn mut pub use mod match package func go defer export extends implements this self super "
    + "null None nil undefined true false True False echo sudo cd local property signal readonly "
    + "SELECT FROM WHERE INSERT UPDATE DELETE INTO VALUES SET JOIN LEFT INNER ON GROUP ORDER BY LIMIT AND OR NOT NULL AS CREATE TABLE").split(" "));
// En orden: comentario, texto entre comillas, direccion (sin color; si no, su // seria comentario), numero o
// color, orden de C, palabra. Sin mirar hacia atras (?<=): el motor de Qt no lo admite.
const PIEZAS = new RegExp([
    /([/]\*[\s\S]*?\*[/]|<!--[\s\S]*?-->|[/]{2}[^\n]*|#(?=[\s!])[^\n]*|^[ \t]*-- [^\n]*)/,
    /("""[\s\S]*?"""|"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'|`(?:[^`\\]|\\.)*`)/,
    /(\w+:[/][/][^\s"'`]*)/,
    /(\d[\w.]*|#[0-9a-fA-F]{3,8}\b)/,
    /(#[a-z]+\b)/,
    /([^\W\d][\w$]*#?|\$\w+)/
].map(r => r.source).join("|"), "gm");
function escapar(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;"); }
function pintar(t, json) {
    let sale = "", va = 0;
    const tinte = (x, cual) => '<span style="color:' + COLORES[cual] + '">' + escapar(x) + "</span>";
    t.replace(PIEZAS, (todo, com, cad, dir, num, orden, pal, en) => {
        sale += escapar(t.slice(va, en));
        va = en + todo.length;
        const cual = com ? "comentario" : num ? "numero" : orden ? "palabra"
            : cad ? (json && t[va] === ":" ? "clave" : "cadena")      // en un JSON, antes de los dos puntos va el nombre
            : pal && PALABRAS.has(pal) && !/[.$-]/.test(t[en - 1] || " ") && t[va] !== "-" ? "palabra"
            : pal && t[va] === "(" ? "funcion" : "";
        sale += cual ? tinte(todo, cual) : escapar(todo);
        return todo;
    });
    return '<div style="white-space:pre-wrap">' + sale + escapar(t.slice(va)) + "</div>";
}

// Un CSV como tabla; la primera fila son los nombres. Sin fondos: Qt solo los pinta detras de las letras.
function tabla(filas) {
    const celda = (x, i) => "<td>" + (i ? escapar(x) : '<b style="color:' + COLORES.cadena + '">' + escapar(x) + "</b>") + "</td>";
    return '<table cellspacing="0" cellpadding="6">' + filas.map((f, i) => "<tr>" + f.map(x => celda(x, i)).join("") + "</tr>").join("") + "</table>";
}

function plano(t) { return (t || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }

// Lo que dice la tarjeta: un solo renglon.
function titulo(c) {
    if (c.tipo === "imagen") return c.medidas && c.medidas[0] ? c.medidas[0] + " × " + c.medidas[1] : "Imagen";
    if (c.clase === "svg") return (c.texto.match(/<title[^>]*>([^<]+)</) || ["", "Dibujo SVG"])[1].trim();
    let t = c.texto;
    if (c.clase === "markdown") t = (t.split("\n").find(r => /[^\s`#>*|:-]/.test(r)) || t).replace(/^\s*(#+|>|[-*+]|\d+\.)\s+/, "").replace(/!?\[([^\]]*)\]\([^)]*\)/g, "$1").replace(/\*\*|`/g, "");
    if (c.clase === "html") t = c.limpio.replace(/<\/?(b|i|em|u|s|strong|code)>/g, "").replace(/<[^>]*>/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#x27;/g, "'").replace(/&amp;/g, "&");
    if (c.clase === "csv") t = c.tabla[0].join(" · ");
    t = t.replace(/\s+/g, " ").trim().slice(0, 160);
    return c.clase === "enlace" ? t.replace(/^\w+:\/\/(www\.)?/, "") : t || "(solo espacios)";
}
function peso(b) { return b < 1024 ? b + " B" : b < 1048576 ? Math.round(b / 1024) + " KB" : (b / 1048576).toFixed(1).replace(".", ",") + " MB"; }
function hace(ms, ahora) {
    const s = Math.max(0, (ahora - ms) / 1000);
    if (s < 60) return "ahora";
    if (s < 3600) return "hace " + Math.floor(s / 60) + " min";
    if (s < 86400) return "hace " + Math.floor(s / 3600) + " h";
    return "hace " + Math.floor(s / 86400) + " d";
}
// Curva del carrusel de osu!: circulo de radio 3 (en medias alturas). 0 al centro.
function curva(centroY, alto) {
    const medio = alto / 2, d = Math.abs(1 - centroY / medio);
    return (3 - Math.sqrt(Math.max(0, 9 - d * d))) * medio;
}
