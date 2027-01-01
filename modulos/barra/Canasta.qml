import QtQuick
import Quickshell
import Quickshell.Io

// Lo que hay en la canasta: cosas que se arrastran o se pegan aqui para soltarlas luego en otra app. Se queda hasta quitarlo,
// tambien al reiniciar. De un archivo solo se recuerda donde esta, salvo los de /tmp y los del portapapeles: esos se
// copian, porque se borran.
Scope {
    id: canasta

    property var cosas: []                  // [{ id, tipo: "archivo" | "enlace" | "texto", valor, propia }]
    property bool arrastra: false           // algo suyo va de salida hacia otra app
    property var faltan: []                 // ids de archivos que ya no existen
    signal llego                            // soltaron algo
    readonly property string carpeta: Quickshell.dataPath("canasta")

    FileView {
        id: archivo
        path: Quickshell.statePath("canasta.json")
        blockLoading: true
        printErrors: false
        onLoaded: { try { const d = JSON.parse(text()); if (Array.isArray(d)) canasta.cosas = d; } catch (e) {} }
    }
    function poner(lista) { cosas = lista; archivo.setText(JSON.stringify(lista) + "\n"); }

    // Solo lo que se puede copiar: aceptar un «mover» haria que la otra app borrara el original.
    function sirve(e) {
        return !arrastra && (e.supportedActions & Qt.CopyAction) !== 0 && (e.hasUrls || e.hasText || e.formats.includes("image/png"));
    }
    function ruta(url) { try { return decodeURIComponent(url.replace(/^file:\/\/[^\/]*/, "")); } catch (e) { return ""; } }
    function aUrl(camino) { return "file://" + camino.split("/").map(encodeURIComponent).join("/"); }
    function nombre(c) {
        if (c.tipo === "texto") return c.valor.trim().replace(/\s+/g, " ").slice(0, 200);
        if (c.tipo === "enlace") return c.valor;
        return ruta(c.valor).replace(/\/+$/, "").split("/").pop() || c.valor;
    }
    // Con `luego`, no se guarda: se le entregan las cosas (para mandarlas al telefono).
    function recibir(e, luego) {
        const urls = e.hasUrls ? e.getDataAsString("text/uri-list").split(/\r?\n/).filter(u => u !== "" && !u.startsWith("#")) : [];
        // Una imagen de una pagina llega como enlace y tambien con sus bytes: se guarda la imagen.
        const bytes = e.formats.includes("image/png") && !urls.some(u => u.startsWith("file:")) ? e.getDataAsArrayBuffer("image/png") : null;
        if (bytes && bytes.byteLength > 0) {
            e.accept(Qt.CopyAction);
            llego();
            const carpeta = luego ? Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-envio" : canasta.carpeta;
            const id = Date.now() + "-0", base = (ruta((urls[0] ?? "").replace(/[?#].*$/, "")).split("/").pop() || "imagen").replace(/\.\w{1,5}$/, "").slice(0, 80);
            escribe.createObject(canasta, { luego: luego ?? null, bytes: bytes, path: carpeta + "/" + id + "/" + base + ".png", cosa: { id: id, tipo: "archivo", valor: aUrl(carpeta + "/" + id + "/" + base + ".png"), propia: true } });
            return;
        }
        e.accept(Qt.CopyAction);
        llego();
        if (luego) { luego(urls, urls.length > 0 ? "" : e.text); return; }
        meter(urls, e.text, e.getDataAsString("application/x-escritorio-nombre"));
    }
    // `nombre`: el que tendra la copia (en el portapapeles los archivos se llaman por su md5).
    function meter(urls, texto, nombre) {
        const copiar = [], suelto = texto.trim();
        const nuevas = urls.length > 0 ? urls.map(u => ({ tipo: u.startsWith("file:") ? "archivo" : "enlace", valor: u }))
                     : /^https?:\/\/\S+$/.test(suelto) ? [{ tipo: "enlace", valor: suelto }]
                     : suelto !== "" ? [{ tipo: "texto", valor: texto }] : [];
        const van = nuevas.filter(n => !cosas.some(c => c.valor === n.valor)).map((n, i) => {
            const id = Date.now() + "-" + i, de = n.tipo === "archivo" ? ruta(n.valor) : "";
            if (de === "" || !nombre && !/^\/(var\/)?tmp\//.test(de)) return { id: id, tipo: n.tipo, valor: n.valor, propia: false };
            const queda = (nombre || de.replace(/\/+$/, "")).split("/").pop();
            copiar.push(de, carpeta + "/" + id, queda);
            return { id: id, tipo: "archivo", valor: aUrl(carpeta + "/" + id + "/" + queda), propia: true };
        });
        if (copiar.length > 0) copia.createObject(canasta, { van: van, command: ["sh", "-c", 'while [ $# -gt 0 ]; do mkdir -p "$2" && cp -r -- "$1" "$2/$3"; shift 3; done', "sh", ...copiar] });
        else if (van.length > 0) poner([...van, ...cosas]);
    }
    // Lo copiado. Primero archivos, luego imagen (una copiada de una pagina trae tambien su enlace), y al final texto.
    property string aviso: ""
    function pegar() {
        if (pega.running) return;
        aviso = "";
        pega.sello = Date.now() + "-0";
        pega.running = true;
    }
    Process {
        id: pega
        property string sello: ""
        command: ["sh", "-c", `
            tipos=$(wl-paste -l 2>/dev/null) || { echo nada; exit; }
            case "$tipos" in *x-kde-passwordManagerHint*) echo clave; exit;; esac
            urls=
            if printf '%s\n' "$tipos" | grep -qx text/uri-list; then urls=$(wl-paste -n -t text/uri-list); fi
            case "$urls" in file:*) printf 'urls\n%s' "$urls"; exit;; esac
            imagen=$(printf '%s\n' "$tipos" | grep -x image/png || printf '%s\n' "$tipos" | grep -m1 -xE 'image/[a-z]+')
            if [ -n "$imagen" ]; then
                mkdir -p "$1" && wl-paste -t "$imagen" > "$1/imagen.\${imagen#image/}" && printf 'imagen\n%s' "$1/imagen.\${imagen#image/}"
                exit
            fi
            if [ -n "$urls" ]; then printf 'urls\n%s' "$urls"; exit; fi
            echo texto; wl-paste -n`, "sh", canasta.carpeta + "/" + sello]
        stdout: StdioCollector {
            onStreamFinished: {
                const i = text.indexOf("\n"), que = text.slice(0, i), dato = text.slice(i + 1);
                if (que === "imagen") canasta.poner([{ id: pega.sello, tipo: "archivo", valor: canasta.aUrl(dato), propia: true }, ...canasta.cosas]);
                else if (que === "urls") canasta.meter(dato.split("\n").map(u => u.trim()).filter(u => u !== "" && !u.startsWith("#")), "");
                else if (que === "texto" && dato.trim() !== "") canasta.meter([], dato);
                else canasta.aviso = que === "clave" ? "Lo copiado es una contraseña: la canasta guarda en el disco, así que no la recibe." : "No hay nada copiado.";
            }
        }
    }
    Component {
        id: escribe
        FileView {
            property var bytes
            property var cosa
            property var luego: null
            preload: false
            onSaved: { if (luego) luego([cosa.valor], ""); else canasta.poner([cosa, ...canasta.cosas]); destroy(); }
            onSaveFailed: e => { console.warn("canasta: no se guardo la imagen", e); destroy(); }
            Component.onCompleted: setData(bytes)
        }
    }
    // Salen en la lista ya copiados; si alguno no se pudo, `revisar` lo marca.
    Component {
        id: copia
        Process {
            property var van: []
            running: true
            onExited: { canasta.poner([...van, ...canasta.cosas]); canasta.revisar(); destroy(); }
        }
    }
    function quitar(cuales) {
        // Solo las copias de la canasta; lo demas no se toca.
        const copias = cuales.filter(c => c.propia && /^\d+-\d+$/.test(c.id)).map(c => carpeta + "/" + c.id);
        if (copias.length > 0) Quickshell.execDetached(["rm", "-rf", "--", ...copias]);
        poner(cosas.filter(c => !cuales.some(q => q.id === c.id)));
    }

    // Lo que recibe la otra app.
    function datos(cuales) {
        const urls = cuales.filter(c => c.tipo !== "texto").map(c => c.valor), d = {};
        if (urls.length > 0) d["text/uri-list"] = urls.join("\r\n") + "\r\n";
        d["text/plain"] = cuales.map(c => c.tipo === "archivo" ? ruta(c.valor) : c.valor).join("\n");
        return d;
    }

    function revisar() {
        const a = cosas.filter(c => c.tipo === "archivo");
        mira.ids = a.map(c => c.id);
        mira.command = ["sh", "-c", 'i=0; for f; do [ -e "$f" ] || echo $i; i=$((i+1)); done', "sh", ...a.map(c => ruta(c.valor))];
        mira.running = true;
    }
    Process {
        id: mira
        property var ids: []
        stdout: StdioCollector { onStreamFinished: canasta.faltan = text.split("\n").filter(l => l !== "").map(l => mira.ids[Number(l)]) }
    }
}
