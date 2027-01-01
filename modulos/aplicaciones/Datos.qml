import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo
import "util.js" as Util

// Aplicaciones instaladas, cuantas veces se abrio cada una y sus ventanas abiertas.
Scope {
    id: datos

    // Se guarda en el estado de Quickshell (~/.local/state), no en el proyecto.
    property var guardado: ({ usos: {}, ultimos: {}, acciones: {}, favoritas: [], privadas: [], emojis: {}, orden: "usos", agrupar: "categoria" })
    FileView {
        id: archivo
        path: Quickshell.statePath("aplicaciones.json")
        blockLoading: true
        printErrors: false      // la primera vez no existe
        onLoaded: {
            try { datos.guardado = Object.assign({}, datos.guardado, JSON.parse(text())); } catch (e) {}
        }
    }
    function guardar(cambios) {
        guardado = Object.assign({}, guardado, cambios);
        archivo.setText(JSON.stringify(guardado, null, 2));
    }

    readonly property var apps: DesktopEntries.applications.values.map(e => {
        const c = Util.categoria([...e.categories]);
        return {
            id: e.id, entrada: e, nombre: e.name, oculta: e.noDisplay, favorita: guardado.favoritas.includes(e.id), privada: guardado.privadas.includes(e.id),
            detalle: e.genericName || e.comment || "",
            extra: Util.plano([e.genericName, e.comment, [...e.keywords].join(" "), e.id, Util.sinonimos([...e.categories])].join(" ")),
            icono: rutaIcono(e.icon), categoria: c.nombre, tono: c.tono,
            acciones: [...e.actions],
            usos: guardado.usos[e.id] ?? 0, ultimo: guardado.ultimos[e.id] ?? 0
        };
    })
    function rutaIcono(i) {
        if (!i) return "";
        return i.startsWith("/") ? "file://" + i : Quickshell.iconPath(i, true);
    }

    // Las categorias que hay, en el orden elegido (las nuevas, al final), como las pide Modos.
    readonly property var fijas: Preferencias.leer("aplicaciones.fijas", [])
    readonly property var iconos: ({ "Juegos": "󰊗", "Desarrollo": "󰅩", "Internet": "󰖟", "Multimedia": "󰎁", "Gráficos": "󰏘", "Oficina": "󰈙", "Sistema": "󰒔", "Utilidades": "󰦬", "Otras": "󰇙" })
    function categoriasDe(conOcultas) {
        const orden = Preferencias.leer("aplicaciones.ordenCategorias", []), lugar = c => orden.includes(c) ? orden.indexOf(c) : 99;
        return [...new Set(apps.filter(a => conOcultas || !a.oculta).map(a => a.categoria))].sort((a, b) => lugar(a) - lugar(b) || a.localeCompare(b))
            .map(c => ({ v: c, i: iconos[c] ?? "󰇙", t: c, recogido: !fijas.includes(c) }));
    }

    // Del que mas se abre, para comparar.
    readonly property int masUsos: Math.max(1, ...apps.map(a => a.usos))
    readonly property int totalUsos: apps.reduce((n, a) => n + a.usos, 0)
    readonly property int abiertas: apps.filter(a => ventanas(a).length > 0).length
    // Letra de osu! segun que tanto se usa frente a la mas usada.
    function rango(usos) {
        const p = usos / masUsos;
        return usos <= 0 ? "D" : p >= 1 ? "X" : p >= 0.6 ? "S" : p >= 0.3 ? "A" : p >= 0.15 ? "B" : "C";
    }
    function usosDe(app, i) { return i < 0 ? app.usos : guardado.acciones[app.id + "/" + app.acciones[i]?.id] ?? 0; }
    function alternarFavorita(app) {
        const f = guardado.favoritas;
        guardar({ favoritas: f.includes(app.id) ? f.filter(k => k !== app.id) : [...f, app.id] });
    }
    // ---- perfiles de fondos y musica (opcional): generales; cada aplicacion usa uno, que se ve y suena al elegirla
    // (FondoDiseno). perfiles: [{ id, nombre, fondos: [rutas], cancion: ruta }]; disenos: { app.id: id del perfil }
    readonly property bool conDisenos: Preferencias.leer("aplicaciones.disenos", false) === true
    readonly property var perfiles: guardado.perfiles ?? []
    function perfilDe(app) { return app ? perfiles.find(p => p.id === guardado.disenos?.[app.id]) ?? null : null; }
    function disenoDe(app) { return conDisenos ? perfilDe(app) : null; }
    function usarPerfil(app, id) {
        const d = Object.assign({}, guardado.disenos);
        if (id) d[app.id] = id; else delete d[app.id];
        guardar({ disenos: d });
        if (id && !conDisenos) Preferencias.poner("aplicaciones.disenos", true);     // elegir uno es querer verlo
    }
    function nuevoPerfil(app) {
        const id = "p" + Date.now();
        let n = 1;
        while (perfiles.some(p => p.nombre === "Perfil " + n)) n++;
        guardar({ perfiles: [...perfiles, { id: id, nombre: "Perfil " + n, fondos: [], cancion: "" }] });
        usarPerfil(app, id);
        return id;
    }
    function cambiarPerfil(id, cambios) { guardar({ perfiles: perfiles.map(p => p.id === id ? Object.assign({}, p, cambios) : p) }); }
    function borrarPerfil(id) {
        const d = {};
        for (const k in guardado.disenos) if (guardado.disenos[k] !== id) d[k] = guardado.disenos[k];
        guardar({ perfiles: perfiles.filter(p => p.id !== id), disenos: d });
    }
    property string volverA: ""             // la aplicacion en la que se abre el menu al regresar de elegir archivos
    property string editando: ""            // y el perfil que se estaba editando
    property string notaDiseno: ""
    // El menu tapa todo y toma el teclado: se cierra mientras se eligen los archivos, y regresa.
    function pedirDiseno(app, perfil, que) {
        if (pide.running) return;
        notaDiseno = "";
        pide.id_ = app.id;
        pide.perfil = perfil;
        pide.que = que;
        pide.running = true;
        Paneles.activo = "";
    }
    Process {
        id: pide
        property string id_: ""
        property string perfil: ""
        property string que: ""
        command: ["python3", Quickshell.shellPath("modulos/aplicaciones/diseno.py"), que]
        stdout: StdioCollector { id: pedido }
        stderr: StdioCollector { id: quejas }
        onExited: codigo => {
            if (codigo === 0) {
                try { const r = JSON.parse(pedido.text); datos.cambiarPerfil(perfil, que === "fondos" ? { fondos: r } : { cancion: r[0] }); } catch (e) {}
            } else if (codigo === 2) datos.notaDiseno = que === "fondos" ? "Ese archivo no sirve: usa PNG, JPG o GIF." : "Ese archivo no sirve: usa MP3, FLAC, OGG, OPUS o WAV.";
            else if (quejas.text.trim() !== "") datos.notaDiseno = "No se pudo abrir la ventana de archivos.";
            datos.editando = perfil;
            datos.volverA = id_;
            Paneles.abrir("aplicaciones");
        }
    }
    // Las que no salen al compartir pantalla: niri no las dibuja y se ve lo de atras (kind="hide", desde
    // niri 26.12). config.kdl incluye este archivo.
    FileView { id: reglas; path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/niri/privadas.kdl"; printErrors: false }
    function alternarPrivada(app) {
        const p = guardado.privadas;
        guardar({ privadas: p.includes(app.id) ? p.filter(k => k !== app.id) : [...p, app.id] });
        escribirPrivadas();
    }
    // Ventanas sueltas, por lo que diga su titulo (una pestana del navegador). Aqui y no en Preferencias: son privadas
    // y no deben ir en un respaldo de ajustes. De tres letras o mas: una sola letra ocultaria casi todo.
    readonly property var titulosPrivados: guardado.titulosPrivados ?? []
    function ponerTitulosPrivados(texto) {
        guardar({ titulosPrivados: [...new Set(texto.split(",").map(t => t.trim()).filter(t => t.length >= 3))] });
        escribirPrivadas();
    }
    function literal(t) { return t.replace(/[!-\/:;=?@\[-`{-~]/g, c => "\\" + c); }     // para la regex de niri
    function escribirPrivadas() {
        // Mismos nombres con los que ventanas() las reconoce. Una regla sin `match` taparia todo: sin apps, no hay regla.
        const nombres = [...new Set(apps.filter(a => guardado.privadas.includes(a.id)).reduce((l, a) => [...l, a.id, a.entrada.startupClass], []).filter(n => n))];
        const cuales = nombres.map(n => '    match app-id=r#"(?i)^' + literal(n) + '$"#\n').join("")
                     + titulosPrivados.map(t => '    match title=r#"(?i)' + literal(t) + '"#\n').join("");
        reglas.setText("// Lo escribe el menu de aplicaciones (Opciones, y sus ajustes). No lo edites.\n"
            + (cuales === "" ? "" : "window-rule {\n" + cuales + '    block-out-from "screencast" kind="hide"\n}\n'));
    }
    function olvidar(app) {
        const usos = Object.assign({}, guardado.usos), ultimos = Object.assign({}, guardado.ultimos), acciones = {};
        delete usos[app.id];
        delete ultimos[app.id];
        for (const k in guardado.acciones) if (!k.startsWith(app.id + "/")) acciones[k] = guardado.acciones[k];
        guardar({ usos: usos, ultimos: ultimos, acciones: acciones });
    }

    // Lo que miden las graficas de Procesos, siempre: asi ya estan llenas al abrir el menu.
    Process {
        id: historial
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "python3", "-I", Quickshell.shellPath("modulos/aplicaciones/historial.py"), Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-historial.json"]
        stderr: SplitParser { onRead: linea => console.warn("historial: " + linea) }
        onExited: revive.start()
    }
    Timer { id: revive; interval: 10000; onTriggered: historial.running = true }

    // Memoria, procesador y tiempo de las que tienen ventanas (consumo.py), mientras el menu este abierto.
    property var consumo: ({})
    property bool medir: false
    onMedirChanged: if (medir) medidor.running = true
    Process {
        id: medidor
        command: ["python3", Quickshell.shellPath("modulos/aplicaciones/consumo.py")]
        stdout: StdioCollector { onStreamFinished: { try { datos.consumo = JSON.parse(text); } catch (e) {} } }
        onExited: if (datos.medir) otra.start()
    }
    Timer { id: otra; interval: 2500; onTriggered: if (datos.medir) medidor.running = true }
    function gasta(app) {
        const v = ventanas(app)[0];
        return v ? consumo[(v.appId || "").toLowerCase()] ?? null : null;
    }

    function ventanas(app) {
        const id = app.id.toLowerCase(), clase = (app.entrada.startupClass || "").toLowerCase();
        return ToplevelManager.toplevels.values.filter(v => {
            const a = (v.appId || "").toLowerCase();
            return a !== "" && (a === id || a === clase);
        });
    }

    function abrir(app, accion) {
        const que = accion ?? app.entrada;
        // Las de terminal necesitan una: Quickshell no la pone. Con --class la ventana lleva el
        // nombre del programa y su pildora sale en el, no en kitty.
        if (app.entrada.runInTerminal) Paneles.lanzar(["kitty", "--class", app.id, "-e", ...que.command], app.entrada.workingDirectory);
        else Paneles.lanzar([...que.command], app.entrada.workingDirectory);
        guardar({
            usos: Object.assign({}, guardado.usos, { [app.id]: (guardado.usos[app.id] ?? 0) + 1 }),
            ultimos: Object.assign({}, guardado.ultimos, { [app.id]: Date.now() }),
            acciones: accion ? Object.assign({}, guardado.acciones, { [app.id + "/" + accion.id]: (guardado.acciones[app.id + "/" + accion.id] ?? 0) + 1 }) : guardado.acciones
        });
    }
}
