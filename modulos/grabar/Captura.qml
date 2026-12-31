import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo

// La pantalla de captura, con la distribucion de Spectacle (KDE): congela lo que se ve, se marca una seccion y
// ahi mismo se dibuja encima. Aqui va el estado; cada pantalla lo muestra con su Lienzo.
// Todo se guarda en "coordenadas de documento": pixeles logicos de niri (o de la imagen, con `imagen`).
Scope {
    id: cap
    readonly property var yo: cap           // dentro de Lienzo, `cap` es su propiedad

    readonly property string programa: Quickshell.shellPath("modulos/grabar/grabar.sh")
    property bool grabando: false           // ya hay una grabacion: no se ofrece otra
    signal grabar(string que)               // "pantalla:<puerto>" | "ventana" | "seccion:WxH+X+Y"

    // ---- ajustes (se recuerdan)
    readonly property var fabrica: ({
        puntero: false, punteroVideo: true, sonido: true, microfono: false, privado: true,
        guardar: true, copiar: true, soltar: false, lupa: "shift", veloClaro: false, recordar: false, retraso: 0,
        carpeta: "", nombre: "Screenshot from %Y-%m-%d %H-%M-%S", formato: "png", apagadas: [], ultima: null, estilos: {},
        camara: "derecha", conCamara: false, repetir: ""
    })
    property var ajustes: Object.assign({}, fabrica)
    FileView {
        id: archivo
        path: Quickshell.statePath("grabar.json")
        blockLoading: true
        printErrors: false
        onLoaded: { try { cap.ajustes = Object.assign({}, cap.fabrica, JSON.parse(text())); } catch (e) {} }
    }
    function poner(clave, v) { const a = Object.assign({}, ajustes); a[clave] = v; ajustes = a; graba.restart(); }
    Timer { id: graba; interval: 400; onTriggered: archivo.setText(JSON.stringify(cap.ajustes) + "\n") }

    // Lo que se puede prender y apagar en la configuracion.
    readonly property var herramientas: [
        { v: "recortar", i: "󰆞", t: "Recortar", fija: true },
        { v: "seleccionar", i: "󰇀", t: "Seleccionar", d: "Mueve o cambia lo que dibujaste" },
        { v: "lapiz", i: "󰏫", t: "Lápiz", d: "Mayús: línea recta" },
        { v: "marcatextos", i: "󰙒", t: "Marcatextos", d: "Mayús: línea recta" },
        { v: "linea", i: "󰕞", t: "Línea", d: "Mayús: ángulos de 45°" },
        { v: "flecha", i: "󰁜", t: "Flecha", d: "Mayús: ángulos de 45°" },
        { v: "rectangulo", i: "󰹟", t: "Rectángulo", d: "Mayús: cuadrado · Ctrl: desde el centro" },
        { v: "elipse", i: "󰺡", t: "Elipse", d: "Mayús: círculo · Ctrl: desde el centro" },
        { v: "pixelar", i: "󰄺", t: "Pixelar", d: "Tapa datos" },
        { v: "difuminar", i: "󰂵", t: "Difuminar", d: "Suaviza una zona" },
        { v: "texto", i: "󰊄", t: "Texto" },
        { v: "numero", i: "󰲠", t: "Número", d: "Marca pasos: 1, 2, 3…" }
    ]
    readonly property var extras: [
        { v: "cuentagotas", i: "󰈊", t: "Cuentagotas", d: "Copia el color de un punto" },
        { v: "regla", i: "󰑭", t: "Regla", d: "Mide en píxeles; no sale en la captura" }
    ]
    readonly property var funciones: [
        { v: "lupa", i: "󰍉", t: "Lupa", d: "Al marcar la sección" },
        { v: "larga", i: "󰡏", t: "Captura larga", d: "Une una página mientras la bajas" },
        { v: "leer", i: "󱄽", t: "Copiar texto", d: "Lee las letras de la captura" },
        { v: "pausa", i: "󰏤", t: "Pausar", d: "Detener un momento la grabación" },
        { v: "recortarVideo", i: "󰩫", t: "Recortar video", d: "El aviso al terminar lo ofrece; también a GIF" },
        { v: "repetir", i: "󰋚", t: "Guardar lo último", d: "Los últimos 30 segundos" },
        { v: "camara", i: "󰖠", t: "Cámara en la esquina", d: "Tu cámara encima del video" },
        { v: "qr", i: "󰐲", t: "Leer códigos QR", d: "Lo dice en el aviso al capturar" }
    ]
    function prendida(f) { return !ajustes.apagadas.includes(f); }
    function prender(f, si) {
        poner("apagadas", ajustes.apagadas.filter(x => x !== f).concat(si ? [] : [f]));
        if (!si && util === f) util = "recortar";
    }

    // ---- la repeticion: un servicio aparte que sigue aunque la UI se recargue
    readonly property string repitiendo: prendida("repetir") ? ajustes.repetir : ""
    readonly property string audio: [ajustes.sonido ? "default_output" : "", ajustes.microfono ? "default_input" : ""].filter(a => a).join("|")
    readonly property string opciones: [ajustes.privado ? "privado" : "", ajustes.punteroVideo ? "" : "sinpuntero", prendida("recortarVideo") ? "recortar" : ""].filter(o => o).join(",")
    onRepitiendoChanged: repetir()
    Component.onCompleted: repetir()
    function repetir() { Quickshell.execDetached([programa, "repetir", repitiendo !== "" ? "pantalla:" + repitiendo : "", audio, opciones]); }
    function guardarUltimos() { Quickshell.execDetached([programa, "ultimos"]); }

    // ---- abrir y cerrar
    property bool abierta: false
    property bool escondida: false          // sigue abierta pero sin verse (mientras se elige donde guardar)
    property bool video: false
    property var monitores: ({})            // puerto -> { x, y, w, h }
    property string encima: ""              // puerto donde esta el raton: ahi van las barras
    property var ventana: null              // la que tenia el foco al abrir
    property string imagen: ""              // se edita este archivo, no la pantalla
    property size tamImagen: Qt.size(0, 0)
    readonly property rect total: {
        if (imagen !== "") return Qt.rect(0, 0, tamImagen.width, tamImagen.height);
        const l = Object.values(monitores);
        if (l.length === 0) return Qt.rect(0, 0, 0, 0);
        const x = Math.min(...l.map(m => m.x)), y = Math.min(...l.map(m => m.y));
        return Qt.rect(x, y, Math.max(...l.map(m => m.x + m.w)) - x, Math.max(...l.map(m => m.y + m.h)) - y);
    }

    function abrir(enVideo) { preparar(enVideo, "", ajustes.retraso); }
    function editar(ruta) { preparar(false, ruta, 0); }
    function preparar(enVideo, ruta, espera) {
        cerrar();
        siguiente.enVideo = enVideo; siguiente.ruta = ruta; faltan = enVideo ? 0 : espera;
        siguiente.restart();
    }
    property int faltan: 0                  // segundos para congelar
    Timer {
        id: siguiente
        property bool enVideo: false
        property string ruta: ""
        interval: cap.faltan > 0 ? 1000 : 60
        repeat: cap.faltan > 0
        triggeredOnStart: false
        onTriggered: { if (cap.faltan > 1) { cap.faltan--; return; } if (cap.faltan === 1) { cap.faltan = 0; restart(); return; } stop(); lee.running = true; }
    }
    Process {
        id: lee
        command: ["sh", "-c", 'printf \'{"salidas":%s,"foco":%s,"ventana":%s,"leer":%s}\' "$(niri msg --json outputs)" "$(niri msg --json focused-output)" "$(niri msg --json focused-window)" "$(command -v tesseract >/dev/null && echo true || echo false)"']
        stdout: StdioCollector {
            onStreamFinished: {
                let d;
                try { d = JSON.parse(text); } catch (e) { return; }
                const m = {};
                for (const s of Object.values(d.salidas)) if (s.logical) m[s.name] = { x: s.logical.x, y: s.logical.y, w: s.logical.width, h: s.logical.height };
                cap.monitores = m;
                cap.encima = d.foco?.name ?? Object.keys(m)[0] ?? "";
                cap.ventana = d.ventana;
                cap.hayLector = d.leer;
                cap.video = siguiente.enVideo;
                cap.imagen = siguiente.ruta;
                cap.tamImagen = Qt.size(0, 0);
                cap.historia = [[]]; cap.paso = 0; cap.elegido = -1; cap.vivo = null; cap.menu = ""; cap.configurando = false; cap.util = "recortar"; cap.medida = null;
                const u = cap.ajustes.ultima;
                cap.sel = cap.ajustes.recordar && u && siguiente.ruta === "" ? cap.dentro(Qt.rect(u[0], u[1], u[2], u[3])) : Qt.rect(0, 0, 0, 0);
                cap.escondida = false;
                cap.abierta = true;
            }
        }
    }
    function cerrar() { siguiente.stop(); faltan = 0; larga = null; abierta = false; escondida = false; menu = ""; }

    // ---- la seccion
    property rect sel: Qt.rect(0, 0, 0, 0)
    readonly property bool haySel: sel.width > 0 && sel.height > 0
    function dentro(r) {
        const t = total, x = Math.max(t.x, r.x), y = Math.max(t.y, r.y);
        const w = Math.min(t.x + t.width, r.x + r.width) - x, h = Math.min(t.y + t.height, r.y + r.height) - y;
        return w > 0 && h > 0 ? Qt.rect(Math.round(x), Math.round(y), Math.round(w), Math.round(h)) : Qt.rect(0, 0, 0, 0);
    }
    function marcar(que) {      // "pantalla" | "todas"
        const m = monitores[encima];
        sel = que === "todas" || imagen !== "" ? total : m ? Qt.rect(m.x, m.y, m.w, m.h) : sel;
    }
    // Lo que se va a capturar: la seccion o, sin ella, la pantalla donde esta el raton.
    readonly property rect zona: { const m = monitores[encima]; return haySel ? sel : imagen !== "" ? total : m ? Qt.rect(m.x, m.y, m.w, m.h) : Qt.rect(0, 0, 0, 0); }

    // ---- lo dibujado. Cada trazo es un objeto que no se modifica: cambiarlo es poner otro, y asi deshacer es volver
    // a la lista anterior. t: tipo; p: puntos o x,y,w,h: caja; g: grosor; c: color; r: relleno; s: sombra;
    // f: fuerza; l: tamano de letra; cl: color de letra; txt; n: numero.
    property string util: "recortar"
    property var historia: [[]]
    property int paso: 0
    readonly property var trazos: historia[paso] ?? []
    property var vivo: null                 // el que se esta dibujando
    property int elegido: -1
    property var medida: null               // la regla: { x1, y1, x2, y2 }
    property bool hayLector: false
    property string menu: ""                // cual menu esta abierto
    property bool configurando: false
    onUtilChanged: { if (util !== "seleccionar") elegido = -1; if (util !== "regla") medida = null; }

    function anotar(lista) { historia = historia.slice(0, paso + 1).concat([lista]); paso = historia.length - 1; }
    function deshacer() { vivo = null; elegido = -1; if (paso > 0) paso--; }
    function rehacer() { elegido = -1; if (paso < historia.length - 1) paso++; }
    function cambiar(i, nuevo) { const l = [...trazos]; l[i] = nuevo; anotar(l); }
    function borrar() { if (elegido < 0) return; const l = [...trazos]; l.splice(elegido, 1); elegido = -1; anotar(l); }

    readonly property var deFabrica: ({
        lapiz: { g: 4, c: "#ff3b30", s: true }, marcatextos: { g: 22, c: "#ffe600" }, linea: { g: 4, c: "#ff3b30", s: true },
        flecha: { g: 5, c: "#ff3b30", s: true }, rectangulo: { g: 4, c: "#ff3b30", r: "", s: true }, elipse: { g: 4, c: "#ff3b30", r: "", s: true },
        pixelar: { f: 12 }, difuminar: { f: 20 }, texto: { l: 26, cl: "#ff3b30", s: true }, numero: { l: 20, cl: "#ffffff", r: "#ff3b30", s: true }
    })
    function estiloDe(t) { return Object.assign({}, deFabrica[t] ?? {}, ajustes.estilos[t] ?? {}); }
    // Lo que muestran las opciones: el trazo elegido o el estilo de la herramienta.
    readonly property var estilo: elegido >= 0 ? trazos[elegido] ?? {} : estiloDe(util)
    property string ultimoCambio: ""
    Timer { id: olvida; interval: 700; onTriggered: cap.ultimoCambio = "" }
    function estilizar(clave, v) {
        if (elegido >= 0) {
            const n = Object.assign({}, trazos[elegido]); n[clave] = v;
            // Arrastrar una barra son muchos cambios seguidos: cuentan como uno al deshacer.
            if (ultimoCambio === elegido + clave) { const h = [...historia], l = [...trazos]; l[elegido] = n; h[paso] = l; historia = h; }
            else cambiar(elegido, n);
            ultimoCambio = elegido + clave; olvida.restart();
            return;
        }
        const e = Object.assign({}, ajustes.estilos); e[util] = Object.assign({}, e[util] ?? {}); e[util][clave] = v;
        poner("estilos", e);
        if (vivo) { const n = Object.assign({}, vivo); n[clave] = v; vivo = n; }
    }
    readonly property int siguienteNumero: trazos.reduce((m, a) => a.t === "numero" ? Math.max(m, a.n) : m, 0) + 1

    function caja(a) {
        if (!a.p) return Qt.rect(Math.min(a.x, a.x + a.w), Math.min(a.y, a.y + a.h), Math.abs(a.w), Math.abs(a.h));
        let x1 = 1e9, y1 = 1e9, x2 = -1e9, y2 = -1e9;
        for (const q of a.p) { x1 = Math.min(x1, q.x); y1 = Math.min(y1, q.y); x2 = Math.max(x2, q.x); y2 = Math.max(y2, q.y); }
        return Qt.rect(x1, y1, x2 - x1, y2 - y1);
    }
    function enPunto(x, y) {                // el de mas arriba que toca ese punto
        for (let i = trazos.length - 1; i >= 0; i--) {
            const a = trazos[i], c = caja(a), m = (a.g ?? 0) / 2 + 5;
            if (x < c.x - m || y < c.y - m || x > c.x + c.width + m || y > c.y + c.height + m) continue;
            if (!a.p || a.p.some((q, j) => j > 0 && lejos(x, y, a.p[j - 1], q) <= m)) return i;
        }
        return -1;
    }
    function lejos(x, y, a, b) {
        const dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
        const t = l > 0 ? Math.max(0, Math.min(1, ((x - a.x) * dx + (y - a.y) * dy) / l)) : 0;
        return Math.hypot(x - a.x - t * dx, y - a.y - t * dy);
    }
    // El trazo `a` llevado de la caja `de` a la caja `en` (mover o cambiar de tamano).
    function llevar(a, de, en) {
        const fx = de.width > 0 ? en.width / de.width : 1, fy = de.height > 0 ? en.height / de.height : 1;
        const n = Object.assign({}, a);
        if (a.p) n.p = a.p.map(q => Qt.point(en.x + (q.x - de.x) * fx, en.y + (q.y - de.y) * fy));
        else { n.x = en.x; n.y = en.y; n.w = en.width; n.h = en.height; }
        if (a.l && fy !== 1) { n.l = Math.max(6, Math.round(a.l * fy)); n.w = a.w * n.l / a.l; n.h = a.h * n.l / a.l; }
        return n;
    }

    // ---- terminar. Cada Lienzo que toque la zona entrega su pedazo; grabar.sh los une, guarda, copia y avisa.
    property var lienzos: ({})
    property int turno: 0
    function terminar(guardar, copiar, otro) {      // otro: "" | "como" | "leer"
        if (video) { empezarVideo(); return; }
        if (vivo) return;
        const z = zona;
        if (z.width < 1) return;
        Sonidos.toca("shutter");
        const base = Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-captura-" + (++turno);
        const cuales = Object.values(lienzos).filter(l => l.toca(z));
        const partes = [];
        let quedan = cuales.length, bien = true;
        medida = null; elegido = -1;
        cuales.forEach((l, i) => l.tomar(z, base + "-" + i + ".png", (ruta, x, y, mide, si) => {
            bien = bien && si; partes.push(ruta, mide + "+0+0", "+" + x + "+" + y);
            if (--quedan > 0) return;
            if (haySel && imagen === "") poner("ultima", [sel.x, sel.y, sel.width, sel.height]);
            if (!bien) { Quickshell.execDetached(["notify-send", "-a", "Captura", "-u", "critical", "No se pudo tomar la captura"]); return; }
            entregar(guardar, copiar, otro, partes);
        }));
    }
    function entregar(guardar, copiar, otro, partes) {
        const a = ajustes, orden = [programa, "listo", guardar ? "1" : "", copiar ? "1" : "", otro, a.carpeta, a.nombre, a.formato, prendida("qr") ? "1" : "", ...partes];
        if (otro !== "como") { cerrar(); Quickshell.execDetached(orden); return; }
        escondida = true; como.command = orden; como.running = true;
    }
    // Guardar como: si se cancela, la captura regresa como estaba.
    Process { id: como; onExited: codigo => { if (codigo === 0) cap.cerrar(); else cap.escondida = false; } }

    // Captura larga: la seccion se queda en una pantalla y deja lugar para los botones, que no deben salir en ella.
    property var larga: null                // { pantalla, mon, zona }
    function empezarLarga(pantalla, mon) {
        const x = Math.max(sel.x, mon.x), y = Math.max(sel.y, mon.y), w = Math.min(sel.x + sel.width, mon.x + mon.w) - x;
        let h = Math.min(sel.y + sel.height, mon.y + mon.h) - y;
        const sitio = 70 * mon.w / pantalla.width;
        if (y - mon.y < sitio && mon.y + mon.h - y - h < sitio) h = mon.y + mon.h - sitio - y;
        cerrar();
        larga = { pantalla: pantalla, mon: mon, zona: Qt.rect(x, y, w, h) };
    }
    LazyLoader {
        active: cap.larga !== null
        CapturaLarga {
            screen: cap.larga?.pantalla ?? null
            mon: cap.larga?.mon ?? { x: 0, y: 0, w: 1, h: 1 }
            zona: cap.larga?.zona ?? Qt.rect(0, 0, 0, 0)
            onCancelada: cap.larga = null
            onLista: (ruta, mide) => { cap.larga = null; cap.entregar(cap.ajustes.guardar, cap.ajustes.copiar || !cap.ajustes.guardar, "", [ruta, mide + "+0+0", "+0+0"]); }
        }
    }

    function empezarVideo() {
        const s = sel, que = haySel ? "seccion:" + s.width + "x" + s.height + "+" + s.x + "+" + s.y : "pantalla:" + encima;
        cerrar(); grabar(que);
    }
    // Una ventana sola: la fotografia niri (aunque este tapada) y se abre aqui para editarla.
    function deVentana(id) {
        cerrar();
        Quickshell.execDetached([programa, "ventana", id === null ? "" : "" + id]);
    }
    function copiarTexto(t, que) { cerrar(); Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy; notify-send -a Captura "$2" "$1"', "sh", t, que]); }

    Variants {
        model: cap.abierta ? Quickshell.screens : []
        Lienzo {
            required property var modelData
            screen: modelData
            cap: yo
        }
    }
    // La cuenta del retraso: se quita antes de congelar.
    LazyLoader {
        active: cap.faltan > 0
        CuentaCaptura { segundos: cap.faltan; onCancelada: cap.cerrar() }
    }
}
