import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// La captura en una pantalla: la imagen congelada, lo dibujado, el velo con la seccion y las barras (ver Captura).
PanelWindow {
    id: lienzo
    property var cap
    readonly property string puerto: screen?.name ?? ""
    readonly property var mon: cap.monitores[puerto] ?? { x: 0, y: 0, w: width, h: height }
    readonly property bool deImagen: cap.imagen !== ""
    readonly property bool aqui: cap.encima === puerto
    // De documento a ventana: (g - ox) * k
    readonly property real k: !deImagen ? width / Math.max(1, mon.w)
        : Math.min(width / Math.max(1, mon.w), (width - 80) / Math.max(1, cap.tamImagen.width), (height - 200) / Math.max(1, cap.tamImagen.height))
    readonly property real ox: deImagen ? (cap.tamImagen.width - width / k) / 2 : mon.x
    readonly property real oy: deImagen ? (cap.tamImagen.height - height / k) / 2 : mon.y
    function vx(g) { return (g - ox) * k; }
    function vy(g) { return (g - oy) * k; }
    function gx(v) { return v / k + ox; }
    function gy(v) { return v / k + oy; }
    readonly property bool lista: cap.video || (deImagen ? foto.status === Image.Ready : fija.item?.hasContent ?? false)
    readonly property rect sel: Qt.rect(vx(cap.sel.x), vy(cap.sel.y), cap.sel.width * k, cap.sel.height * k)
    // Las barras: en la pantalla de la seccion o, sin ella, en la del raton.
    readonly property bool conBarras: lista && !cap.escondida && marca.modo === "" && !(cap.vivo && cap.vivo.t !== "texto")
        && (cap.haySel && !deImagen ? cap.sel.x + cap.sel.width / 2 >= mon.x && cap.sel.x + cap.sel.width / 2 < mon.x + mon.w
                                      && cap.sel.y + cap.sel.height / 2 >= mon.y && cap.sel.y + cap.sel.height / 2 <= mon.y + mon.h : aqui)

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-captura-privado"      // no sale en lo que se comparte: ensenaria las apps ocultas
    // Hasta tener la imagen no toma nada, para que no se cierren los menus que se quieren capturar.
    WlrLayershell.keyboardFocus: aqui && lista && !cap.escondida ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { item: lienzo.lista && !cap.escondida ? todo : null }

    Component.onCompleted: { const l = Object.assign({}, cap.lienzos); l[puerto] = lienzo; cap.lienzos = l; }
    Component.onDestruction: { const l = Object.assign({}, cap.lienzos); if (l[puerto] === lienzo) { delete l[puerto]; cap.lienzos = l; } }

    // ---- entregar un pedazo de la imagen, con lo dibujado
    function toca(z) {
        if (deImagen) return aqui;
        return z.x < mon.x + mon.w && z.x + z.width > mon.x && z.y < mon.y + mon.h && z.y + z.height > mon.y;
    }
    function tomar(z, ruta, listo) {        // listo(ruta, x, y, "WxH", bien): x,y donde va dentro de z, en pixeles de verdad
        const m = deImagen ? Qt.rect(0, 0, cap.tamImagen.width, cap.tamImagen.height) : Qt.rect(mon.x, mon.y, mon.w, mon.h);
        const x = Math.max(z.x, m.x), y = Math.max(z.y, m.y), w = Math.min(z.x + z.width, m.x + m.width) - x, h = Math.min(z.y + z.height, m.y + m.height) - y;
        const real = deImagen || !(fija.item?.sourceSize.width > 0) ? 1 : fija.item.sourceSize.width / mon.w;
        // grabToImage multiplica lo que se le pide por la escala de Qt (1.2) y redondea: se pide un poco de mas,
        // lo que de enteros, y grabar.sh corta lo que sobra. Asi cada pixel sale igual que en la pantalla.
        const d = lienzo.devicePixelRatio, aw = Math.round(w * real), ah = Math.round(h * real);
        const justo = n => { let i = n; while (i < n + 100 && Math.abs(i / d - Math.round(i / d)) > 0.0001) i++; return i; };
        const pw = justo(aw), ph = justo(ah);
        marco.recorte = Qt.rect(x, y, pw / real, ph / real);
        const bien = marco.grabToImage(r => {
            const si = r.saveToFile(ruta);
            marco.recorte = Qt.rect(0, 0, 0, 0);
            listo(ruta, Math.round((x - z.x) * real), Math.round((y - z.y) * real), aw + "x" + ah, si);
        }, Qt.size(Math.round(pw / d), Math.round(ph / d)));
        if (!bien) listo(ruta, 0, 0, "", false);
    }

    Item {
        id: todo
        anchors.fill: parent
        opacity: lienzo.cap.escondida ? 0 : 1

        Rectangle { anchors.fill: parent; visible: lienzo.deImagen; color: "#e6101214" }

        // ---- la imagen y lo dibujado. Al tomarla, el marco se encoge a la seccion: es lo que se guarda.
        Item {
            id: marco
            property rect recorte: Qt.rect(0, 0, 0, 0)
            readonly property bool tomando: recorte.width > 0
            clip: true
            visible: !lienzo.cap.video && (!lienzo.deImagen || lienzo.aqui)
            x: tomando ? lienzo.vx(recorte.x) : 0
            y: tomando ? lienzo.vy(recorte.y) : 0
            width: tomando ? recorte.width * lienzo.k : lienzo.width
            height: tomando ? recorte.height * lienzo.k : lienzo.height
            Item {
                id: doc
                transformOrigin: Item.TopLeft
                scale: lienzo.k
                x: -lienzo.ox * lienzo.k - marco.x
                y: -lienzo.oy * lienzo.k - marco.y
                Loader {
                    id: fija
                    active: !lienzo.deImagen && !lienzo.cap.video
                    x: lienzo.mon.x; y: lienzo.mon.y
                    width: lienzo.mon.w; height: lienzo.mon.h
                    sourceComponent: ScreencopyView { captureSource: lienzo.screen; live: false; paintCursor: lienzo.cap.ajustes.puntero }
                }
                Image {
                    id: foto
                    source: lienzo.deImagen ? "file://" + encodeURI(lienzo.cap.imagen).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
                    cache: false
                    asynchronous: true
                    onStatusChanged: { if (status === Image.Ready) lienzo.cap.tamImagen = Qt.size(implicitWidth, implicitHeight); else if (status === Image.Error) lienzo.cap.cerrar(); }
                }
                Repeater {
                    model: lienzo.cap.trazos
                    Trazo {
                        required property var modelData
                        required property int index
                        cap: lienzo.cap
                        base: lienzo.deImagen ? foto : fija
                        a: marca.movido && index === lienzo.cap.elegido ? marca.movido : modelData
                        visible: !(lienzo.cap.vivo?.de === index)
                    }
                }
                Trazo {
                    id: enVivo
                    visible: lienzo.cap.vivo !== null
                    cap: lienzo.cap
                    base: lienzo.deImagen ? foto : fija
                    a: lienzo.cap.vivo ?? { t: "linea", p: [Qt.point(0, 0)] }
                    escribiendo: lienzo.cap.vivo?.t === "texto" && lienzo.aqui
                    // Al final del turno: el campo y `escribiendo` cambian por separado.
                    onCampoChanged: Qt.callLater(enfocar)
                    onEscribiendoChanged: Qt.callLater(enfocar)
                    function enfocar() { if (escribiendo && campo?.cursorPosition !== undefined) { campo.forceActiveFocus(); campo.cursorPosition = campo.length; } }
                }
            }
        }

        // ---- el velo: cuatro lados alrededor de la seccion
        Item {
            anchors.fill: parent
            readonly property color tono: lienzo.cap.ajustes.veloClaro ? "#ffffff" : "#000000"
            readonly property bool dibuja: !lienzo.cap.haySel && (lienzo.cap.util !== "recortar" || lienzo.cap.trazos.length > 0) && !lienzo.cap.video
            opacity: !lienzo.lista || dibuja || lienzo.deImagen && !lienzo.cap.haySel ? 0 : lienzo.cap.haySel ? 0.5 : 0.25
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(180); easing.type: Easing.OutCubic } }
            id: velo
            readonly property rect s: lienzo.cap.haySel ? lienzo.sel : Qt.rect(0, 0, 0, 0)
            readonly property real x1: Math.max(0, Math.min(width, s.x))
            readonly property real x2: Math.max(0, Math.min(width, s.x + s.width))
            readonly property real y1: Math.max(0, Math.min(height, s.y))
            readonly property real y2: Math.max(0, Math.min(height, s.y + s.height))
            Rectangle { width: parent.width; height: velo.y1; color: velo.tono }
            Rectangle { y: velo.y2; width: parent.width; height: parent.height - y; color: velo.tono }
            Rectangle { y: velo.y1; width: velo.x1; height: velo.y2 - velo.y1; color: velo.tono }
            Rectangle { x: velo.x2; y: velo.y1; width: parent.width - x; height: velo.y2 - velo.y1; color: velo.tono }
        }

        // ---- el raton: marcar, dibujar, mover
        MouseArea {
            id: marca
            anchors.fill: parent
            enabled: lienzo.lista
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property string modo: ""        // lo que se arrastra: "nueva", "mover", una orilla ("ai", "d"...), "trazo", "regla"
            property point ini              // donde empezo, en documento
            property rect antes
            property var movido: null       // el trazo elegido mientras se arrastra
            property point aqui: Qt.point(0, 0)
            property bool mayus: false
            readonly property var c: lienzo.cap
            readonly property bool fijo: c.vivo?.t === "texto"
            cursorShape: modo === "mover" ? Qt.ClosedHandCursor : c.util !== "recortar" ? (c.util === "seleccionar" ? Qt.ArrowCursor : c.util === "texto" ? Qt.IBeamCursor : Qt.CrossCursor)
                : ({ ai: Qt.SizeFDiagCursor, bd: Qt.SizeFDiagCursor, ad: Qt.SizeBDiagCursor, bi: Qt.SizeBDiagCursor, a: Qt.SizeVerCursor, b: Qt.SizeVerCursor, i: Qt.SizeHorCursor, d: Qt.SizeHorCursor, mover: Qt.OpenHandCursor })[orilla(mouseX, mouseY)] ?? Qt.CrossCursor

            // Que parte de la seccion hay en ese punto de la ventana.
            function orilla(x, y) {
                if (!c.haySel) return "";
                const s = lienzo.sel, m = 9;
                if (x < s.x - m || x > s.x + s.width + m || y < s.y - m || y > s.y + s.height + m) return "";
                const o = (Math.abs(y - s.y) <= m ? "a" : Math.abs(y - s.y - s.height) <= m ? "b" : "") + (Math.abs(x - s.x) <= m ? "i" : Math.abs(x - s.x - s.width) <= m ? "d" : "");
                return o || "mover";
            }
            onEntered: if (!fijo && !pressed) c.encima = lienzo.puerto
            onPressed: m => {
                todo.forceActiveFocus();
                const x = lienzo.gx(m.x), y = lienzo.gy(m.y);
                ini = Qt.point(x, y); mayus = m.modifiers & Qt.ShiftModifier;
                if (c.menu !== "") { c.menu = ""; return; }
                if (fijo) { lienzo.fijarTexto(); return; }
                if (m.button === Qt.RightButton) { if (c.elegido >= 0) c.elegido = -1; else c.sel = Qt.rect(0, 0, 0, 0); return; }
                const t = c.util;
                if (t === "recortar" || c.video) {
                    const o = orilla(m.x, m.y);
                    antes = c.sel;
                    modo = o === "mover" && c.sel.width === c.total.width && c.sel.height === c.total.height ? "nueva" : o || "nueva";
                    return;
                }
                if (t === "cuentagotas") { gotas.leer(x, y, hex => c.copiarTexto(hex, "Color copiado")); return; }
                if (t === "regla") { c.medida = { x1: x, y1: y, x2: x, y2: y }; modo = "regla"; return; }
                if (t === "seleccionar") {
                    if (c.elegido >= 0) {
                        const q = c.caja(c.trazos[c.elegido]), d = 9 / lienzo.k;
                        const e = [["ai", q.x, q.y], ["ad", q.x + q.width, q.y], ["bi", q.x, q.y + q.height], ["bd", q.x + q.width, q.y + q.height]].find(e => Math.abs(x - e[1]) <= d && Math.abs(y - e[2]) <= d);
                        if (e) { antes = q; modo = "tam:" + e[0]; return; }
                    }
                    c.elegido = c.enPunto(x, y);
                    if (c.elegido >= 0) { antes = c.caja(c.trazos[c.elegido]); modo = "llevar"; }
                    return;
                }
                const e = c.estiloDe(t);
                if (t === "texto") {
                    const i = c.enPunto(x, y);
                    if (i >= 0 && c.trazos[i].t === "texto") c.vivo = Object.assign({ de: i }, c.trazos[i]);
                    else c.vivo = Object.assign({ t: t, txt: "", x: x, y: y - e.l * 0.6, w: 0, h: 0 }, e);
                    return;
                }
                if (t === "numero") { const d = e.l * 1.9; c.anotar(c.trazos.concat([Object.assign({ t: t, n: c.siguienteNumero, x: x - d / 2, y: y - d / 2, w: d, h: d }, e)])); return; }
                c.vivo = Object.assign({ t: t }, e, ["lapiz", "marcatextos", "linea", "flecha"].includes(t) ? { p: [Qt.point(x, y)] } : { x: x, y: y, w: 0, h: 0 });
                modo = "trazo";
            }
            onPositionChanged: m => {
                const x = lienzo.gx(m.x), y = lienzo.gy(m.y);
                aqui = Qt.point(x, y); mayus = m.modifiers & Qt.ShiftModifier;
                if (!pressed || modo === "") return;
                const dx = x - ini.x, dy = y - ini.y, a = antes;
                if (modo === "nueva") { c.sel = c.dentro(Qt.rect(Math.min(x, ini.x), Math.min(y, ini.y), Math.abs(dx), Math.abs(dy))); return; }
                if (modo === "mover") {
                    const t = c.total;
                    c.sel = Qt.rect(Math.round(Math.max(t.x, Math.min(t.x + t.width - a.width, a.x + dx))), Math.round(Math.max(t.y, Math.min(t.y + t.height - a.height, a.y + dy))), a.width, a.height);
                    return;
                }
                if (modo === "regla") {
                    let q = { x1: ini.x, y1: ini.y, x2: x, y2: y };
                    if (mayus) { if (Math.abs(dx) > Math.abs(dy)) q.y2 = ini.y; else q.x2 = ini.x; }
                    c.medida = q; return;
                }
                if (modo === "llevar") { movido = c.llevar(c.trazos[c.elegido], a, Qt.rect(a.x + dx, a.y + dy, a.width, a.height)); return; }
                if (modo.startsWith("tam:")) { const r = estirar(a, modo.slice(4), dx, dy); movido = c.llevar(c.trazos[c.elegido], a, r); return; }
                if (modo === "trazo") {
                    const v = Object.assign({}, c.vivo), libre = v.t === "lapiz" || v.t === "marcatextos";
                    if (v.p) {
                        if (libre && !mayus) { const u = v.p[v.p.length - 1]; if (Math.hypot(x - u.x, y - u.y) < 1.5) return; v.p = v.p.concat([Qt.point(x, y)]); }
                        else {
                            let f = Qt.point(x, y);
                            if (mayus) { const g = Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) * Math.PI / 4, l = dx * Math.cos(g) + dy * Math.sin(g); f = Qt.point(ini.x + l * Math.cos(g), ini.y + l * Math.sin(g)); }
                            v.p = [v.p[0], f];
                        }
                    } else {
                        let w = dx, h = dy;
                        if (mayus) { const l = Math.max(Math.abs(w), Math.abs(h)); w = w < 0 ? -l : l; h = h < 0 ? -l : l; }
                        if (m.modifiers & Qt.ControlModifier) { v.x = ini.x - w; v.y = ini.y - h; v.w = 2 * w; v.h = 2 * h; }
                        else { v.x = ini.x; v.y = ini.y; v.w = w; v.h = h; }
                    }
                    c.vivo = v;
                    return;
                }
                const r = estirar(a, modo, dx, dy);
                c.sel = c.dentro(r);
            }
            function estirar(a, o, dx, dy) {
                let x1 = a.x, y1 = a.y, x2 = a.x + a.width, y2 = a.y + a.height;
                if (o.includes("i")) x1 += dx; if (o.includes("d")) x2 += dx;
                if (o.includes("a")) y1 += dy; if (o.includes("b")) y2 += dy;
                return Qt.rect(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1), Math.abs(y2 - y1));
            }
            onReleased: {
                const era = modo, v = c.vivo;
                modo = "";
                if (movido) { const n = movido; movido = null; if (era === "llevar" ? Math.hypot(aqui.x - ini.x, aqui.y - ini.y) > 1 : true) c.cambiar(c.elegido, n); return; }
                if (era === "trazo" && v) {
                    c.vivo = null;
                    if (v.p ? v.p.length > 1 : Math.abs(v.w) > 2 && Math.abs(v.h) > 2) {
                        if (!v.p) { const q = c.caja(v); v.x = q.x; v.y = q.y; v.w = q.width; v.h = q.height; }
                        c.anotar(c.trazos.concat([v]));
                    }
                }
                if (era === "nueva" && c.sel.width * c.sel.height < 16) c.sel = Qt.rect(0, 0, 0, 0);
                else if (era === "nueva" && c.ajustes.soltar && c.haySel) lienzo.aceptar();
            }
            onDoubleClicked: m => { if (m.button === Qt.LeftButton && c.util === "recortar" && orilla(m.x, m.y) !== "") { modo = ""; lienzo.aceptar(); } }
        }

        // ---- la orilla de la seccion y sus agarraderas
        Item {
            visible: lienzo.cap.haySel && lienzo.lista
            x: lienzo.sel.x; y: lienzo.sel.y
            width: lienzo.sel.width; height: lienzo.sel.height
            readonly property bool viva: lienzo.cap.util === "recortar" || lienzo.cap.video
            Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border.width: 1; border.color: parent.viva ? Tema.acento : "#ffffff" }
            Repeater {
                model: parent.viva && marca.modo === "" ? [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]] : []
                Rectangle {
                    required property var modelData
                    width: 11; height: 11; radius: 5.5
                    x: modelData[0] * parent.width - 5.5
                    y: modelData[1] * parent.height - 5.5
                    color: Tema.acento
                    border.width: 1.5
                    border.color: "#ffffff"
                }
            }
        }
        // El trazo elegido
        Rectangle {
            readonly property var a: marca.movido ?? lienzo.cap.trazos[lienzo.cap.elegido]
            readonly property rect q: a ? lienzo.cap.caja(a) : Qt.rect(0, 0, 0, 0)
            visible: a !== undefined && lienzo.cap.elegido >= 0
            x: lienzo.vx(q.x) - 3; y: lienzo.vy(q.y) - 3
            width: q.width * lienzo.k + 6; height: q.height * lienzo.k + 6
            color: "transparent"
            border.width: 1
            border.color: Tema.acento
            Repeater {
                model: [[0, 0], [1, 0], [0, 1], [1, 1]]
                Rectangle { required property var modelData; width: 9; height: 9; radius: 2; x: modelData[0] * parent.width - 4.5; y: modelData[1] * parent.height - 4.5; color: "#ffffff"; border.width: 1; border.color: Tema.acento }
            }
        }

        // ---- la regla
        Item {
            id: regla
            readonly property var m: lienzo.cap.medida
            visible: m !== null
            readonly property real x1: m ? lienzo.vx(m.x1) : 0
            readonly property real y1: m ? lienzo.vy(m.y1) : 0
            readonly property real x2: m ? lienzo.vx(m.x2) : 0
            readonly property real y2: m ? lienzo.vy(m.y2) : 0
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "#000000"; strokeWidth: 4; fillColor: "transparent"; startX: regla.x1; startY: regla.y1; PathLine { x: regla.x2; y: regla.y2 } }
                ShapePath { strokeColor: Tema.amarillo; strokeWidth: 2; fillColor: "transparent"; startX: regla.x1; startY: regla.y1; PathLine { x: regla.x2; y: regla.y2 } }
            }
            Etiqueta {
                x: Math.max(4, Math.min(lienzo.width - width - 4, (regla.x1 + regla.x2) / 2 + 12)); y: Math.max(4, Math.min(lienzo.height - height - 4, (regla.y1 + regla.y2) / 2 + 12))
                readonly property real w: regla.m ? Math.abs(regla.m.x2 - regla.m.x1) : 0
                readonly property real h: regla.m ? Math.abs(regla.m.y2 - regla.m.y1) : 0
                text: Math.round(Math.hypot(w, h)) + " px" + (w >= 1 && h >= 1 ? "   (" + Math.round(w) + " × " + Math.round(h) + ")" : "")
            }
        }
        component Etiqueta: Rectangle {
            property alias text: dice.text
            width: dice.implicitWidth + 16; height: 26; radius: 6
            color: Tema.alfa(Tema.fondoMedio, 0.95)
            border.width: 1; border.color: Tema.superficie
            Letra { id: dice; anchors.centerIn: parent; osu: 15; peso: Font.Bold }
        }
        // Lo que mide la seccion, junto al raton mientras se marca.
        Etiqueta {
            visible: lienzo.aqui && lienzo.cap.haySel && marca.modo !== "" && lienzo.cap.util === "recortar"
            x: marca.mouseX + 18 + width > lienzo.width ? marca.mouseX - width - 18 : marca.mouseX + 18
            y: Math.max(4, Math.min(lienzo.height - height - 4, marca.mouseY - 34))
            text: lienzo.cap.sel.width + " × " + lienzo.cap.sel.height
        }
        Etiqueta {
            visible: lienzo.conBarras && !lienzo.cap.haySel && lienzo.cap.util === "recortar" && lienzo.cap.trazos.length === 0 && !lienzo.deImagen && lienzo.cap.menu === "" && !lienzo.cap.configurando && !lupa.visible
            anchors.centerIn: parent
            height: 40; radius: 20; width: implicitWidth
            implicitWidth: guia.implicitWidth + 40
            Letra { id: guia; anchors.centerIn: parent; text: "Arrastra para marcar una sección"; osu: 20; peso: Font.DemiBold }
        }

        // ---- la lupa y el cuentagotas
        Canvas {
            id: gotas
            property var luego: null
            property point donde
            width: 1; height: 1
            opacity: 0
            property string url: ""
            property var toma: null         // se guarda: al soltarlo se borra la imagen
            readonly property bool hace: lienzo.cap.util === "cuentagotas" && lienzo.lista && lienzo.aqui
            onHaceChanged: {
                if (!hace) { if (url !== "") unloadImage(url); url = ""; toma = null; lista = false; return; }
                fija.grabToImage(r => { if (!hace) return; toma = r; url = "" + r.url; loadImage(url); }, Qt.size(lienzo.mon.w, lienzo.mon.h));
            }
            property bool lista: false
            onImageLoaded: lista = true
            function pixel(x, y) {
                if (url === "" || !isImageLoaded(url)) return "";
                const q = getContext("2d");
                if (!q) return "";
                q.clearRect(0, 0, 1, 1);
                q.drawImage(url, Math.floor(x - lienzo.mon.x), Math.floor(y - lienzo.mon.y), 1, 1, 0, 0, 1, 1);
                const d = q.getImageData(0, 0, 1, 1).data;
                return "#" + [d[0], d[1], d[2]].map(v => v.toString(16).padStart(2, "0")).join("");
            }
            function leer(x, y, f) { const h = pixel(x, y); if (h !== "") f(h); }
        }
        Item {
            id: lupa
            readonly property bool color: lienzo.cap.util === "cuentagotas"
            readonly property bool marcando: lienzo.cap.util === "recortar" && !lienzo.cap.video && lienzo.cap.prendida("lupa") && (lienzo.cap.ajustes.lupa === "siempre" ? marca.modo !== "" || !lienzo.cap.haySel : marca.mayus)
            visible: lienzo.aqui && lienzo.lista && marca.containsMouse && (color || marcando) && lienzo.cap.menu === "" && !lienzo.cap.configurando
            readonly property int celdas: 19
            width: 152; height: 152
            x: marca.mouseX + 24 + width > lienzo.width ? marca.mouseX - width - 24 : marca.mouseX + 24
            y: marca.mouseY + 24 + height + 34 > lienzo.height ? marca.mouseY - height - 58 : marca.mouseY + 24
            Rectangle { anchors.fill: parent; anchors.margins: -2; color: "#000000"; border.width: 2; border.color: "#ffffff"; radius: 4 }
            ShaderEffectSource {
                anchors.fill: parent
                sourceItem: lupa.visible ? marco : null
                sourceRect: { const l = lupa.celdas * lienzo.k; return Qt.rect(lienzo.vx(Math.floor(marca.aqui.x)) - (l - lienzo.k) / 2, lienzo.vy(Math.floor(marca.aqui.y)) - (l - lienzo.k) / 2, l, l); }
                textureSize: Qt.size(lupa.celdas, lupa.celdas)
                smooth: false
            }
            Rectangle { anchors.centerIn: parent; width: 10; height: 10; color: "transparent"; border.width: 1; border.color: "#ffffff"; Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border.width: 1; border.color: "#000000" } }
            Etiqueta {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height + 6
                readonly property string hex: lupa.color && lupa.visible ? (gotas.url, gotas.lista, gotas.pixel(marca.aqui.x, marca.aqui.y)) : ""
                text: lupa.color ? hex || "…" : Math.floor(marca.aqui.x - lienzo.mon.x) + ", " + Math.floor(marca.aqui.y - lienzo.mon.y)
                Rectangle { visible: lupa.color; anchors.right: parent.left; anchors.rightMargin: 6; width: 26; height: 26; radius: 6; color: parent.hex || "transparent"; border.width: 1; border.color: "#ffffff" }
            }
        }

        // ---- las barras
        BarraFlotante {
            id: dibujo
            mostrar: lienzo.conBarras && !lienzo.cap.video && !lienzo.cap.configurando
            z: lienzo.cap.menu.startsWith("color:") ? 5 : 1
            readonly property bool cabe: lienzo.sel.y - height - 14 >= 4
            enX: (lienzo.cap.haySel ? lienzo.sel.x + lienzo.sel.width / 2 : lienzo.width / 2) - width / 2
            enY: !lienzo.cap.haySel ? 10 : cabe ? lienzo.sel.y - height - 12 : Math.max(0, lienzo.sel.y) + 12
            BotonCaptura { icono: "󰕌"; texto: "Deshacer"; ayuda: "Ctrl+Z"; enabled: lienzo.cap.paso > 0; onPulsado: lienzo.cap.deshacer() }
            BotonCaptura { icono: "󰑎"; texto: "Rehacer"; ayuda: "Ctrl+Mayús+Z"; enabled: lienzo.cap.paso < lienzo.cap.historia.length - 1; onPulsado: lienzo.cap.rehacer() }
            Raya {}
            Repeater {
                model: lienzo.cap.herramientas.filter(h => h.fija || lienzo.cap.prendida(h.v))
                BotonCaptura {
                    required property var modelData
                    icono: modelData.i; texto: modelData.t; ayuda: modelData.d ?? ""
                    marcado: lienzo.cap.util === modelData.v
                    enabled: modelData.v !== "seleccionar" || lienzo.cap.trazos.length > 0
                    onPulsado: { lienzo.fijarTexto(); lienzo.cap.menu = ""; lienzo.cap.util = modelData.v; }
                }
            }
            Raya { visible: lienzo.cap.extras.some(h => lienzo.cap.prendida(h.v)) }
            Repeater {
                model: lienzo.cap.extras.filter(h => lienzo.cap.prendida(h.v) && !(h.v === "cuentagotas" && lienzo.deImagen))
                BotonCaptura {
                    required property var modelData
                    icono: modelData.i; texto: modelData.t; ayuda: modelData.d ?? ""
                    marcado: lienzo.cap.util === modelData.v
                    onPulsado: { lienzo.fijarTexto(); lienzo.cap.menu = ""; lienzo.cap.util = marcado ? "recortar" : modelData.v; }
                }
            }
        }
        component Raya: Item { implicitWidth: 9; implicitHeight: 34; Rectangle { anchors.centerIn: parent; width: 1; height: 22; color: Tema.superficie } }
        EstiloCaptura {
            cap: lienzo.cap
            mostrar: dibujo.mostrar && hay
            z: 4
            enX: dibujo.x + (dibujo.width - width) / 2
            // Arriba de la otra si va pegada a la seccion y cabe; si no, abajo.
            enY: lienzo.cap.haySel && dibujo.cabe && dibujo.y - height - 6 >= 4 ? dibujo.y - height - 6 : dibujo.y + dibujo.height + 6
        }

        component Salidas: Row {
            id: salidas
            property bool letras: true
            readonly property var c: lienzo.cap
            readonly property bool foto: !c.video
            spacing: 2
            Letra { anchors.verticalCenter: parent.verticalCenter; leftPadding: 10; rightPadding: 8; text: salidas.c.zona.width + " × " + salidas.c.zona.height; osu: 16; peso: Font.Bold; tono: Tema.textoSuave }
            BotonCaptura { conTexto: true; principal: true; tono: salidas.foto ? Tema.acento : Tema.rojo; icono: salidas.foto ? "󰄬" : "󰑊"; texto: salidas.foto ? "Aceptar" : "Grabar"; onPulsado: lienzo.aceptar() }
            BotonCaptura { conTexto: true; icono: "󰅖"; texto: "Cancelar"; onPulsado: salidas.c.cerrar() }
            BotonCaptura { visible: salidas.foto; icono: "󰆓"; texto: "Guardar"; ayuda: "Ctrl+S"; onPulsado: lienzo.salir(true, false, "") }
            BotonCaptura { visible: salidas.foto; icono: "󰳻"; texto: "Guardar como…"; ayuda: "Ctrl+Mayús+S"; onPulsado: lienzo.salir(false, false, "como") }
            BotonCaptura { visible: salidas.foto; icono: "󰆏"; texto: "Copiar"; ayuda: "Ctrl+C"; onPulsado: lienzo.salir(false, true, "") }
            BotonCaptura { visible: salidas.foto && salidas.c.haySel && !lienzo.deImagen && salidas.c.prendida("larga"); icono: "󰡏"; texto: "Captura larga"; ayuda: "Baja por la página y se une"; onPulsado: salidas.c.empezarLarga(lienzo.screen, lienzo.mon) }
            BotonCaptura { visible: salidas.foto && salidas.c.hayLector && salidas.c.prendida("leer"); icono: "󱄽"; texto: "Copiar el texto"; ayuda: "Lee las letras de la imagen"; onPulsado: lienzo.salir(false, false, "leer") }
        }
        // Junto a la seccion, para terminar.
        BarraFlotante {
            id: cierre
            mostrar: lienzo.conBarras && lienzo.cap.haySel && !lienzo.cap.configurando
            readonly property bool cabe: lienzo.sel.y + lienzo.sel.height + height + 14 <= lienzo.height
            enX: lienzo.sel.x + lienzo.sel.width / 2 - width / 2
            enY: cabe ? lienzo.sel.y + lienzo.sel.height + 12 : Math.min(lienzo.height, lienzo.sel.y + lienzo.sel.height) - height - 12
            Salidas {}
        }
        // La principal, abajo al centro. Se quita si estorba a la seccion.
        BarraFlotante {
            id: principal
            readonly property rect s: lienzo.sel
            readonly property real x0: (lienzo.width - width) / 2
            readonly property real y0: lienzo.height - height - 12
            readonly property bool estorba: lienzo.cap.haySel && s.x < x0 + width + 8 && s.x + s.width > x0 - 8 && (s.y + s.height > y0 - 8 || cierre.y + cierre.height > y0 - 6)
            mostrar: lienzo.conBarras && !estorba && !lienzo.cap.configurando
            z: ["foto", "video", "opciones"].includes(lienzo.cap.menu) ? 5 : 1
            enX: x0
            enY: y0
            Salidas { visible: !lienzo.cap.haySel }
            Raya { visible: !lienzo.cap.haySel }
            MenuCaptura {
                cap: lienzo.cap
                nombre: "foto"; icono: "󰄀"; texto: "Nueva captura"; conTexto: true
                opciones: [
                    { i: "󰆞", t: "Sección", d: "Congela otra vez la pantalla", hacer: () => lienzo.cap.abrir(false) },
                    { i: "󰍹", t: "Esta pantalla", hacer: () => lienzo.foto("pantalla") },
                    ...(Object.keys(lienzo.cap.monitores).length > 1 ? [{ i: "󰍺", t: "Todas las pantallas", hacer: () => lienzo.foto("todas") }] : []),
                    ...(lienzo.cap.ventana ? [{ i: "󰣆", t: "Ventana activa", d: lienzo.cap.ventana.title || lienzo.cap.ventana.app_id || "", hacer: () => lienzo.cap.deVentana(lienzo.cap.ventana.id) }] : []),
                    { i: "󱂬", t: "Elegir ventana", d: "Haz clic en la que quieras", hacer: () => lienzo.cap.deVentana(null) }
                ]
            }
            MenuCaptura {
                cap: lienzo.cap
                visible: !lienzo.cap.grabando || lienzo.cap.repitiendo !== ""
                nombre: "video"; icono: "󰑊"; texto: "Grabar"; conTexto: true
                opciones: [
                    { i: "󰆞", t: "Sección", d: "Arrastra para marcarla", hacer: () => lienzo.cap.abrir(true) },
                    { i: "󰍹", t: "Esta pantalla", hacer: () => { lienzo.cap.cerrar(); lienzo.cap.grabar("pantalla:" + lienzo.puerto); } },
                    { i: "󱂬", t: "Ventana", d: "La eliges en el siguiente paso", hacer: () => { lienzo.cap.cerrar(); lienzo.cap.grabar("ventana"); } },
                    ...(lienzo.cap.repitiendo !== "" ? [{ i: "󰋚", t: "Guardar los últimos 30 s", d: "De la pantalla " + lienzo.cap.repitiendo, hacer: () => { lienzo.cap.cerrar(); lienzo.cap.guardarUltimos(); } }] : [])
                ]
            }
            MenuCaptura {
                cap: lienzo.cap
                nombre: "opciones"; icono: "󰘮"; texto: "Opciones"; conTexto: true
                readonly property var aj: lienzo.cap.ajustes
                function sw(i, t, clave) { return { i: i, t: t, sw: true, si: aj[clave], hacer: () => lienzo.cap.poner(clave, !aj[clave]) }; }
                opciones: [
                    { titulo: "Captura" },
                    sw("󰍽", "Incluir el puntero", "puntero"),
                    { i: "󱎫", t: "Retraso", paso: aj.retraso, hacer: v => lienzo.cap.poner("retraso", v) },
                    { titulo: "Grabación" },
                    sw("󰍽", "Incluir el puntero", "punteroVideo"),
                    sw("󰕾", "Sonido del equipo", "sonido"),
                    sw("󰍬", "Micrófono", "microfono"),
                    ...(lienzo.cap.prendida("camara") ? [sw("󰖠", "Mi cámara en la esquina", "conCamara")] : []),
                    sw("󰈉", "Respetar apps ocultas", "privado"),
                    ...(lienzo.cap.prendida("repetir") ? [{ i: "󰋚", t: "Repetición de 30 s", d: aj.repetir !== "" ? "Pantalla " + aj.repetir : "Siempre lista para guardar", sw: true, si: aj.repetir !== "", hacer: () => lienzo.cap.poner("repetir", aj.repetir !== "" ? "" : lienzo.puerto) }] : []),
                    { i: "󰒓", t: "Configuración…", hacer: () => lienzo.cap.configurando = true }
                ]
            }
        }
        Loader {
            anchors.fill: parent
            active: lienzo.cap.configurando && lienzo.aqui && lienzo.lista
            z: 10
            sourceComponent: Item {
                MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: lienzo.cap.configurando = false }
                AjustesCaptura { cap: lienzo.cap; onCerrar: { lienzo.cap.configurando = false; todo.forceActiveFocus(); } }
            }
        }

        // ---- teclado, como en Spectacle: flechas mueven (Alt: cambian el tamano, Mayus: de uno en uno)
        focus: true
        Keys.onPressed: e => {
            const c = lienzo.cap, ctrl = e.modifiers & Qt.ControlModifier, may = e.modifiers & Qt.ShiftModifier;
            e.accepted = true;
            if (e.key === Qt.Key_Shift) marca.mayus = true;
            if (e.key === Qt.Key_Escape) {
                if (c.configurando) { c.configurando = false; todo.forceActiveFocus(); }
                else if (c.menu !== "") c.menu = "";
                else if (c.vivo) { lienzo.fijarTexto(); c.vivo = null; }
                else c.cerrar();
                return;
            }
            if (c.configurando || c.vivo) { e.accepted = false; return; }
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) lienzo.aceptar();
            else if (ctrl && e.key === Qt.Key_Z) { if (may) c.rehacer(); else c.deshacer(); }
            else if (ctrl && e.key === Qt.Key_Y) c.rehacer();
            else if (ctrl && e.key === Qt.Key_C) lienzo.salir(false, true, "");
            else if (ctrl && e.key === Qt.Key_S) lienzo.salir(!may, false, may ? "como" : "");
            else if (ctrl && e.key === Qt.Key_A) c.marcar("pantalla");
            else if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) c.borrar();
            else if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(e.key) && c.haySel) {
                const n = may ? 1 : 10, dx = e.key === Qt.Key_Left ? -n : e.key === Qt.Key_Right ? n : 0, dy = e.key === Qt.Key_Up ? -n : e.key === Qt.Key_Down ? n : 0, s = c.sel, t = c.total;
                if (e.modifiers & Qt.AltModifier) c.sel = c.dentro(Qt.rect(s.x, s.y, Math.max(1, s.width + dx), Math.max(1, s.height + dy)));
                else c.sel = Qt.rect(Math.max(t.x, Math.min(t.x + t.width - s.width, s.x + dx)), Math.max(t.y, Math.min(t.y + t.height - s.height, s.y + dy)), s.width, s.height);
            } else e.accepted = false;
        }
        Keys.onReleased: e => { if (e.key === Qt.Key_Shift) marca.mayus = false; }
    }

    function aceptar() { salir(cap.ajustes.guardar, cap.ajustes.copiar || !cap.ajustes.guardar, ""); }
    function salir(guardar, copiar, otro) { fijarTexto(); cap.menu = ""; cap.terminar(guardar, copiar, otro); }
    function foto(que) { if (cap.video) { cap.abrir(false); return; } cap.marcar(que); }
    // Lo escrito se queda como un trazo mas; vacio, se quita.
    function fijarTexto() {
        const v = cap.vivo, t = enVivo.campo;
        if (!v || v.t !== "texto" || !t) return;
        const n = Object.assign({}, v, { txt: t.text, w: t.implicitWidth, h: t.implicitHeight }), l = [...cap.trazos];
        delete n.de;
        cap.vivo = null;
        if (v.de !== undefined) { if (n.txt.trim() === "") l.splice(v.de, 1); else l[v.de] = n; }
        else if (n.txt.trim() !== "") l.push(n);
        else return;
        cap.anotar(l);
        todo.forceActiveFocus();
    }
}
