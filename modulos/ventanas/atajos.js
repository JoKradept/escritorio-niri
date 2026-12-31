.pragma library

// De NiriAjustes.atajos a filas para leer: que hace (en español), sus teclas y el grupo.

const GRUPOS = ["Escritorio", "Ventanas y columnas", "Espacios de trabajo", "Pantallas", "Captura", "Volumen, música y brillo", "Sesión", "Otros"];

const ACCIONES = {
    "close-window": "Cerrar la ventana", "quit": "Cerrar la sesión", "toggle-overview": "Abrir o cerrar la vista general",
    "open-overview": "Abrir la vista general", "close-overview": "Cerrar la vista general",
    "show-hotkey-overlay": "Ver la ayuda de atajos", "power-off-monitors": "Apagar las pantallas", "power-on-monitors": "Prender las pantallas",
    "toggle-keyboard-shortcuts-inhibit": "Dejar o quitar los atajos a la app", "suspend": "Suspender", "switch-layout": "Cambiar el idioma del teclado",
    "do-screen-transition": "Suavizar un cambio de pantalla", "toggle-debug-tint": "Teñir para depurar",
    "screenshot": "Capturar una parte de la pantalla", "screenshot-screen": "Capturar toda la pantalla", "screenshot-window": "Capturar la ventana",
    "focus-column-left": "Enfocar la columna de la izquierda", "focus-column-right": "Enfocar la columna de la derecha",
    "focus-column-first": "Enfocar la primera columna", "focus-column-last": "Enfocar la última columna",
    "focus-column-right-or-first": "Enfocar la columna de la derecha, con vuelta", "focus-column-left-or-last": "Enfocar la columna de la izquierda, con vuelta",
    "focus-window-down": "Enfocar la ventana de abajo", "focus-window-up": "Enfocar la ventana de arriba",
    "focus-window-or-workspace-down": "Enfocar la ventana o el espacio de abajo", "focus-window-or-workspace-up": "Enfocar la ventana o el espacio de arriba",
    "focus-window-down-or-column-left": "Enfocar abajo o a la izquierda", "focus-window-down-or-column-right": "Enfocar abajo o a la derecha",
    "focus-window-up-or-column-left": "Enfocar arriba o a la izquierda", "focus-window-up-or-column-right": "Enfocar arriba o a la derecha",
    "focus-window-previous": "Volver a la ventana anterior",
    "move-column-left": "Mover la columna a la izquierda", "move-column-right": "Mover la columna a la derecha",
    "move-column-to-first": "Mover la columna al principio", "move-column-to-last": "Mover la columna al final",
    "move-window-down": "Mover la ventana abajo", "move-window-up": "Mover la ventana arriba",
    "move-window-down-or-to-workspace-down": "Mover la ventana abajo o al espacio de abajo",
    "move-window-up-or-to-workspace-up": "Mover la ventana arriba o al espacio de arriba",
    "consume-or-expel-window-left": "Meter o sacar la ventana por la izquierda", "consume-or-expel-window-right": "Meter o sacar la ventana por la derecha",
    "consume-window-into-column": "Meter una ventana en la columna", "expel-window-from-column": "Sacar la ventana de la columna",
    "swap-window-left": "Intercambiar la ventana con la izquierda", "swap-window-right": "Intercambiar la ventana con la derecha",
    "switch-preset-column-width": "Cambiar el ancho de la columna", "switch-preset-column-width-back": "Cambiar el ancho de la columna, al revés",
    "switch-preset-window-width": "Cambiar el ancho de la ventana", "switch-preset-window-height": "Cambiar el alto de la ventana",
    "switch-preset-window-height-back": "Cambiar el alto de la ventana, al revés", "reset-window-height": "Devolver el alto a la ventana",
    "maximize-column": "Agrandar la columna a todo el ancho", "maximize-window-to-edges": "Maximizar la ventana",
    "fullscreen-window": "Pantalla completa", "toggle-windowed-fullscreen": "Pantalla completa dentro de la ventana",
    "expand-column-to-available-width": "Ocupar el ancho libre", "center-column": "Centrar la columna", "center-window": "Centrar la ventana",
    "center-visible-columns": "Centrar las columnas visibles",
    "toggle-window-floating": "Hacer flotar o fijar la ventana", "move-window-to-floating": "Hacer flotar la ventana",
    "move-window-to-tiling": "Fijar la ventana", "switch-focus-between-floating-and-tiling": "Pasar entre ventanas flotantes y fijas",
    "focus-floating": "Enfocar las ventanas flotantes", "focus-tiling": "Enfocar las ventanas fijas",
    "toggle-column-tabbed-display": "Ver la columna en pestañas", "toggle-window-rule-opacity": "Prender o quitar la transparencia",
    "focus-workspace-down": "Ir al espacio de abajo", "focus-workspace-up": "Ir al espacio de arriba", "focus-workspace-previous": "Ir al espacio anterior",
    "move-column-to-workspace-down": "Llevar la columna al espacio de abajo", "move-column-to-workspace-up": "Llevar la columna al espacio de arriba",
    "move-window-to-workspace-down": "Llevar la ventana al espacio de abajo", "move-window-to-workspace-up": "Llevar la ventana al espacio de arriba",
    "move-workspace-down": "Bajar el espacio de trabajo", "move-workspace-up": "Subir el espacio de trabajo",
    "focus-monitor-left": "Enfocar la pantalla de la izquierda", "focus-monitor-right": "Enfocar la pantalla de la derecha",
    "focus-monitor-up": "Enfocar la pantalla de arriba", "focus-monitor-down": "Enfocar la pantalla de abajo",
    "focus-monitor-next": "Enfocar la pantalla siguiente", "focus-monitor-previous": "Enfocar la pantalla anterior",
    "move-column-to-monitor-left": "Llevar la columna a la pantalla izquierda", "move-column-to-monitor-right": "Llevar la columna a la pantalla derecha",
    "move-column-to-monitor-up": "Llevar la columna a la pantalla de arriba", "move-column-to-monitor-down": "Llevar la columna a la pantalla de abajo",
    "move-window-to-monitor-left": "Llevar la ventana a la pantalla izquierda", "move-window-to-monitor-right": "Llevar la ventana a la pantalla derecha",
    "move-window-to-monitor-up": "Llevar la ventana a la pantalla de arriba", "move-window-to-monitor-down": "Llevar la ventana a la pantalla de abajo",
    "move-workspace-to-monitor-left": "Llevar el espacio a la pantalla izquierda", "move-workspace-to-monitor-right": "Llevar el espacio a la pantalla derecha",
    "move-workspace-to-monitor-up": "Llevar el espacio a la pantalla de arriba", "move-workspace-to-monitor-down": "Llevar el espacio a la pantalla de abajo"
};

// Las que llevan el numero de un espacio: 1..9 caben en una sola fila.
const NUMERADAS = {
    "focus-workspace": "Ir al espacio de trabajo", "move-column-to-workspace": "Llevar la columna al espacio de trabajo",
    "move-window-to-workspace": "Llevar la ventana al espacio de trabajo"
};

const TECLAS = {
    mod: "Super", super: "Super", ctrl: "Ctrl", control: "Ctrl", shift: "Shift", alt: "Alt", iso_level3_shift: "AltGr",
    left: "←", right: "→", up: "↑", down: "↓", page_up: "Re Pág", page_down: "Av Pág", home: "Inicio", end: "Fin",
    return: "Enter", space: "Espacio", escape: "Esc", tab: "Tab", delete: "Supr", insert: "Insert", backspace: "Borrar", print: "Impr Pant",
    slash: "/", comma: ",", period: ".", minus: "−", equal: "=", plus: "+", bracketleft: "[", bracketright: "]", grave: "`",
    semicolon: ";", apostrophe: "'", backslash: "\\",
    wheelscrollup: "Rueda ↑", wheelscrolldown: "Rueda ↓", wheelscrollleft: "Rueda ←", wheelscrollright: "Rueda →",
    touchpadscrollup: "Touchpad ↑", touchpadscrolldown: "Touchpad ↓", touchpadscrollleft: "Touchpad ←", touchpadscrollright: "Touchpad →",
    mousemiddle: "Clic medio", mouseleft: "Clic", mouseright: "Clic derecho", mouseback: "Botón atrás", mouseforward: "Botón adelante",
    xf86audioraisevolume: "Subir volumen", xf86audiolowervolume: "Bajar volumen", xf86audiomute: "Silenciar", xf86audiomicmute: "Silenciar micrófono",
    xf86audioplay: "Reproducir", xf86audiopause: "Pausa", xf86audiostop: "Detener", xf86audionext: "Siguiente pista", xf86audioprev: "Pista anterior",
    xf86monbrightnessup: "Subir brillo", xf86monbrightnessdown: "Bajar brillo"
};

// Como se llaman las flechas y demas al escribirlas en el buscador.
const DICHAS = { "←": "izquierda", "→": "derecha", "↑": "arriba", "↓": "abajo", "Re Pág": "repag", "Av Pág": "avpag", "/": "slash" };

function tecla(t) { return TECLAS[t.toLowerCase()] ?? (t.length === 1 ? t.toUpperCase() : t.replace(/^XF86/, "")); }

function orden(a) {
    const orden = a.args.join(" ");
    if (orden.indexOf("ipc call grabar") >= 0 || (a.accion !== "spawn" && a.accion !== "spawn-sh")) return null;
    const modulo = orden.match(/ipc call (\w+)/);
    if (modulo) return ["Escritorio", "Abrir " + modulo[1]];
    const sonido = "Volumen, música y brillo";
    const volumen = orden.match(/set-volume.*?([+-])(\s|$)/);
    if (volumen) return [sonido, volumen[1] === "+" ? "Subir el volumen" : "Bajar el volumen"];
    if (/set-mute.*SOURCE/.test(orden)) return [sonido, "Silenciar o activar el micrófono"];
    if (/set-mute/.test(orden)) return [sonido, "Silenciar o activar el sonido"];
    const musica = orden.match(/playerctl (play-pause|stop|previous|next)/);
    if (musica) return [sonido, { "play-pause": "Pausar o seguir la música", "stop": "Detener la música", "previous": "Canción anterior", "next": "Canción siguiente" }[musica[1]]];
    if (/brightnessctl/.test(orden)) return [sonido, /\+/.test(orden) ? "Subir el brillo" : "Bajar el brillo"];
    if (/\borca\b/.test(orden)) return ["Otros", "Prender o apagar el lector de pantalla"];
    if (/swaylock|hyprlock|bloquear/.test(orden)) return ["Sesión", "Bloquear la pantalla"];
    return ["Otros", a.accion === "spawn" ? "Abrir " + a.args[0].split("/").pop() : "Ejecutar: " + orden];
}

function describir(a) {
    const n = a.args[0] ?? "";
    let g = "Otros", t = ACCIONES[a.accion];
    const o = orden(a);
    if (o) { g = o[0]; t = o[1]; }
    else if (a.args.join(" ").indexOf("ipc call grabar") >= 0) { g = "Captura"; t = "Capturar o grabar la pantalla"; }
    else if (NUMERADAS[a.accion]) { g = "Espacios de trabajo"; t = NUMERADAS[a.accion] + (/^\d+$/.test(n) ? " (por número)" : " «" + n + "»"); }
    else {
        if (a.accion === "set-column-width") t = n.indexOf("-") === 0 ? "Hacer la columna más angosta" : "Hacer la columna más ancha";
        else if (a.accion === "set-window-height") t = n.indexOf("-") === 0 ? "Hacer la ventana más baja" : "Hacer la ventana más alta";
        else if (a.accion === "set-window-width") t = n.indexOf("-") === 0 ? "Hacer la ventana más angosta" : "Hacer la ventana más ancha";
        if (/screenshot/.test(a.accion)) g = "Captura";
        else if (/monitors|quit|suspend|inhibit/.test(a.accion)) g = "Sesión";
        else if (/monitor/.test(a.accion)) g = "Pantallas";
        else if (/workspace|overview/.test(a.accion)) g = "Espacios de trabajo";
        else if (/window|column|floating|tiling/.test(a.accion)) g = "Ventanas y columnas";
    }
    // Los titulos en ingles que trae la configuracion de fabrica de niri.
    const titulo = a.titulo.replace(/^Open a Terminal:/, "Abrir la terminal:").replace(/^Run an Application:/, "Abrir el lanzador:")
        .replace(/^Lock the Screen:/, "Bloquear la pantalla:");
    return { grupo: g, texto: titulo || t || "Acción de niri: " + a.accion };
}

// [{ grupo, texto, combos: [["Super", "←"], ...], palabras }], en el orden de GRUPOS.
function filas(atajos) {
    const vistas = {}, sale = [];
    for (const a of atajos) {
        const d = describir(a);
        const clave = d.grupo + "|" + d.texto;
        if (!vistas[clave]) sale.push(vistas[clave] = { grupo: d.grupo, texto: d.texto, combos: [], crudo: [] });
        vistas[clave].combos.push(a.teclas.split("+").map(tecla));
        vistas[clave].crudo.push(a.teclas, a.accion);
    }
    for (const f of sale) {
        const dichas = [];
        for (const c of f.combos) dichas.push(c.join("+"), c.join(" "), c.map(t => DICHAS[t] ?? t).join(" "));
        f.palabras = dichas.concat(f.crudo, ["atajo tecla shortcut keybind windows"]).join(" ");
        // 1, 2, 3... con los mismos modificadores: una sola combinacion "1 – 9".
        const juntas = {};
        f.combos = f.combos.filter(c => {
            const n = c[c.length - 1], antes = c.slice(0, -1);
            if (!/^\d$/.test(n)) return true;
            const g = juntas[antes.join("+")];
            if (g && Number(n) === g.hasta + 1) {
                g.hasta = Number(n);
                g.combo[g.combo.length - 1] = g.desde + " – " + n;
                return false;
            }
            juntas[antes.join("+")] = { desde: n, hasta: Number(n), combo: c };
            return true;
        });
        delete f.crudo;
    }
    // Por grupos sin usar sort: el de QML revuelve el orden de tu configuracion.
    return [].concat(...GRUPOS.map(g => sale.filter(f => f.grupo === g)));
}
