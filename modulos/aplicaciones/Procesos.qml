import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.nucleo
import "util.js" as Util

// Pestana Procesos: el equipo en vivo, como btop pero con los renglones de la clasificacion de osu!.
// Las aplicaciones o los procesos y, abajo, el elegido, para terminarlo. Las graficas estan en Equipo.
Item {
    id: vista

    property var ficha
    property var datos
    property bool activa: false
    property real arriba: 0             // donde empieza dentro de la pantalla: de ahi sale la diagonal
    property string ambito: "apps"      // apps | todos | suyos
    property string orden: "cpu"        // cpu | ram | nombre
    readonly property real k: Tema.inclinacion
    readonly property real derecha: ficha.derecha

    property var monitor                // el de la ficha: tambien lo usan las graficas de arriba (Equipo)

    // ---- de que aplicacion es cada uno (icono, nombre bonito, categoria)
    readonly property var porClave: {
        const m = {};
        for (const a of datos.apps) {
            for (const c of [a.id, a.entrada.startupClass, ficha.v.programa(a)]) {
                const k = (c || "").toLowerCase();
                if (k !== "" && (!m[k] || m[k].oculta)) m[k] = a;
            }
        }
        return m;
    }
    function appDe(p) { return p ? porClave[(p.app || p.nombre).toLowerCase()] ?? null : null; }
    property var iconos: ({})
    function iconoDe(p) {
        if (!p) return "";
        const a = appDe(p);
        if (a) return a.icono;
        const n = p.app || p.nombre;
        if (iconos[n] === undefined) iconos[n] = Quickshell.iconPath(n.toLowerCase(), true);
        return iconos[n];
    }

    // ---- que se ve
    readonly property string claveApp: {
        const a = ficha.app, v = a ? datos.ventanas(a)[0] : null;
        return v ? "v:" + (v.appId || "").toLowerCase() : "";
    }
    readonly property var filas: {
        const d = vista.monitor.dato;
        if (!d) return [];
        const l = ambito === "apps" ? d.apps : ambito === "todos" ? d.procesos : d.procesos.filter(p => p.de === claveApp);
        return [...l].sort((a, b) => orden === "nombre" ? Util.plano(nombreDe(a)).localeCompare(Util.plano(nombreDe(b)))
                                   : b[orden] - a[orden] || b.ram - a.ram).slice(0, 60);
    }
    readonly property var mapa: { const m = {}; for (const p of filas) m[p.id] = p; return m; }
    readonly property var lugares: { const m = {}; filas.forEach((p, i) => m[p.id] = i); return m; }
    function nombreDe(p) { return p.app ? appDe(p)?.nombre ?? p.app : ambito === "apps" ? appDe(p)?.nombre ?? p.nombre : p.nombre; }

    // Como calificacion: mientras menos gasta, mejor letra (y color).
    function rango(p) {
        const v = orden === "ram" ? p.ram / 200 : p.cpu;
        return v >= 20 ? "D" : v >= 8 ? "C" : v >= 3 ? "B" : v >= 0.5 ? "A" : "S";
    }
    function porciento(n) { return n.toFixed(1).replace(".", ",") + " %"; }

    // ---- el elegido: el que se pulsa, o la aplicacion del menu si esta abierta
    property string elegido: ""
    onClaveAppChanged: elegido = claveApp
    readonly property var suyo: {
        const d = vista.monitor.dato;
        return d && elegido !== "" ? d.apps.find(p => p.id === elegido) ?? d.procesos.find(p => p.id === elegido) ?? null : null;
    }

    component Puesto: FilaPuesto {
        property var p: null
        readonly property var a: vista.appDe(p)
        imagen: vista.iconoDe(p)
        glifo: "󰘔"
        nombre: p ? vista.nombreDe(p) : ""
        insignia: a ? vista.datos.iconos[a.categoria] ?? "󰇙" : p?.puede ? "󰘔" : "󰒔"
        tono: a ? Tema[a.tono] : p?.puede ? Tema.acento : Tema.naranja
        hace: p ? Util.duracion(p.desde) : ""
        titulo1: vista.orden === "ram" ? "PROCESADOR" : "MEMORIA"
        dato1: p ? vista.orden === "ram" ? vista.porciento(p.cpu) : Util.memoria(p.ram) : ""
        titulo2: p?.pid ? "PID" : "PROCESOS"
        dato2: p ? "" + (p.pid ?? p.n) : ""
        numero: p ? vista.orden === "ram" ? Util.memoria(p.ram) : vista.porciento(p.cpu) : ""
        rango: p ? vista.rango(p) : "S"
    }

    // Un clic entre dos renglones no llega al fondo, que cerraria el menu.
    MouseArea {
        width: vista.derecha - vista.k * (vista.arriba + 40)
        height: parent.height - 50
        acceptedButtons: Qt.AllButtons
        onWheel: r => rueda.rueda(r)
    }

    // ---- la lista
    Item {
        id: tabla
        width: parent.width
        height: parent.height - 50 - (vista.suyo ? 116 : 0)
        // Los renglones se crean conforme se baja: son 60 y caben unos 8.
        property int hechos: 1
        readonly property int alcanza: Math.ceil((Math.max(rueda.valor, rueda.meta) + height) / 54) + 2
        // Entran como en osu!: 20 px y 300 ms, una cada 30 ms. Las que se crean al bajar ya estan en su lugar.
        property double desde: 0
        property bool vacia: true           // los datos tardan: la tanda cuenta desde el primer renglon
        property int antes: 0               // los que habia antes de bajar
        signal entrar
        function renovar() { desde = Date.now(); }
        Connections {
            target: vista
            function onAmbitoChanged() { tabla.renovar(); }
            function onActivaChanged() { if (vista.activa) { tabla.renovar(); tabla.entrar(); } }
            function onFilasChanged() { if (vista.filas.length === 0) tabla.vacia = true; }
        }
        // Al abrir, uno por cuadro: todos juntos traban la entrada del menu. Al bajar, los que falten.
        FrameAnimation {
            running: !tabla.vacia && tabla.hechos < tabla.alcanza
            onTriggered: { tabla.antes = tabla.hechos; tabla.hechos = Date.now() - tabla.desde < 500 ? tabla.hechos + 1 : tabla.alcanza; }
        }
        Salientes { id: salientes; lista: vista.filas.slice(0, tabla.hechos).map(p => ({ clave: p.id })) }
        Recorrido { id: rueda; porMuesca: 108; maximo: Math.max(0, vista.filas.length * 54 + 155 - tabla.height); onMaximoChanged: if (meta > maximo) meta = maximo }
        Item {
            anchors.fill: parent
            clip: true
            Repeater {
                // Solo los nombres: con los datos, cada muestra crearia de nuevo los renglones.
                model: ScriptModel { values: salientes.mostradas; objectProp: "clave" }
                Puesto {
                    id: uno
                    required property var modelData
                    required property int index
                    readonly property string clave: modelData.clave
                    readonly property var actual: vista.mapa[clave] ?? null
                    // Se termino o ya no cabe: se va desde donde estaba, con su numero.
                    readonly property bool fuera: actual === null
                    property int ultimo: 0
                    readonly property int renglon: vista.lugares[clave] ?? ultimo     // `index` pasa por otros lugares al reordenar
                    onRenglonChanged: ultimo = renglon
                    property real sale: fuera ? 1 : 0
                    Behavior on sale { NumberAnimation { duration: Movimiento.ms(120); easing.type: Easing.OutQuad } }
                    enabled: !fuera
                    onActualChanged: if (actual) p = actual
                    // Los que no se ven cambian de lugar sin animarse.
                    readonly property bool cerca: Math.abs(uno.renglon * 54 - rueda.meta - tabla.height / 2) < tabla.height / 2 + 54
                    property real lugar: 5 + renglon * 54
                    Behavior on lugar { enabled: uno.visible || uno.cerca; NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
                    y: lugar - rueda.valor
                    x: vista.derecha + 2 - width - vista.k * (vista.arriba + tabla.y + y + height / 2) - 20 * (1 - entra) - 10 * sale
                    visible: y > -height && y < tabla.height
                    // Se desvanece de arriba abajo al tocar una orilla de la lista; arriba, mas mientras mas se ha bajado.
                    readonly property real orilla: Math.min(50, Math.log10(Math.max(rueda.valor, 0) + 1) * 50)
                    velo: y + 50 >= tabla.height ? Qt.vector2d(Math.min(1, 1 - (y - tabla.height) / 50), 1 - (y + 50 - tabla.height) / 50)
                        : y < orilla ? Qt.vector2d(1 - (orilla - y) / 50, Math.min(1, 1 - (orilla - y - 50) / 50)) : Qt.vector2d(1, 1)
                    property real entra: 1
                    opacity: entra * (1 - sale)
                    property int espera: 0
                    function llegar(ms) { if (!Movimiento.anima) return; espera = ms; entra = 0; entrada.restart(); }
                    Connections { target: tabla; function onEntrar() { uno.llegar(30 * Math.max(0, uno.index - Math.floor(rueda.valor / 54))); } }
                    SequentialAnimation {
                        id: entrada
                        PauseAnimation { duration: Movimiento.ms(uno.espera) }
                        NumberAnimation { target: uno; property: "entra"; to: 1; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
                    }
                    Component.onCompleted: {
                        p = actual;
                        ultimo = renglon;
                        if (tabla.vacia) { tabla.vacia = false; tabla.renovar(); }
                        const van = Date.now() - tabla.desde;
                        if (van < 500) llegar(Math.max(0, 30 * index - van));
                        else if (index < tabla.antes) llegar(0);        // un proceso nuevo
                    }
                    puesto: "#" + (renglon + 1)
                    propia: clave === vista.elegido
                    onPulsada: vista.elegido = propia ? "" : clave
                }
            }
        }
        Letra {
            visible: vista.filas.length === 0
            x: 160
            y: 100
            text: !vista.monitor.dato ? "Midiendo…" : vista.ambito === "suyos" ? "La aplicación elegida no está abierta" : "Nada por aquí"
            osu: 20
            tono: Tema.contenido
        }
    }

    // ---- el elegido, fijo abajo
    Item {
        id: abajo
        y: parent.height - 50 - 116
        width: parent.width
        height: 112
        readonly property var p: vista.suyo
        property var ultimo: null           // para que no se vacie mientras se va
        onPChanged: if (p) ultimo = p
        visible: asoma.valor < 0.98
        opacity: 1 - asoma.valor
        transform: Translate { x: -100 * asoma.valor }
        Resorte { id: asoma; inicio: 1; meta: abajo.p ? 0 : 1; dura: abajo.p ? 600 : 300 }
        Cuna { borde: vista.derecha; enY: vista.arriba + abajo.y; parte: 1.055; height: 100 }
        MouseArea { width: vista.derecha - 130; height: 100; acceptedButtons: Qt.AllButtons }
        Letra {
            x: 36
            y: 11
            width: botones.x - x - 10
            text: abajo.ultimo ? abajo.ultimo.usuario + " · " + abajo.ultimo.comando : ""
            osu: 14
            peso: Font.Medium
            tono: Tema.contenido
        }
        Row {
            id: botones
            x: vista.derecha + 24 - width - vista.k * (vista.arriba + abajo.y + y + height / 2)
            y: 6
            spacing: 5
            readonly property var ventana: abajo.ultimo?.app ? ToplevelManager.toplevels.values.find(v => (v.appId || "").toLowerCase() === abajo.ultimo.app.toLowerCase()) ?? null : null
            Boton { visible: botones.ventana !== null; texto: "Ir"; implicitHeight: 26; activeFocusOnTab: false; onPulsado: { botones.ventana.activate(); vista.ficha.v.cerrar(); } }
            BotonSeguro { id: bien; visible: abajo.ultimo?.puede ?? false; accion: "Terminar"; implicitHeight: 26; activeFocusOnTab: false; onConfirmado: monitor.terminar(abajo.ultimo, false) }
            BotonSeguro { id: mal; visible: abajo.ultimo?.puede ?? false; accion: "Forzar"; implicitHeight: 26; activeFocusOnTab: false; onConfirmado: monitor.terminar(abajo.ultimo, true) }
            Letra { visible: !(abajo.ultimo?.puede ?? true); anchors.verticalCenter: parent.verticalCenter; text: "Del sistema: no se puede terminar"; osu: 14; peso: Font.Bold; tono: Tema.naranja }
            Connections { target: vista; function onElegidoChanged() { bien.pregunta = false; mal.pregunta = false; } }
        }
        Puesto {
            p: abajo.ultimo
            y: 40
            x: vista.derecha + 28 - width - vista.k * (vista.arriba + abajo.y + y + height / 2)
            propia: true
            puesto: { const i = vista.filas.findIndex(f => f.id === vista.elegido); return i < 0 ? "—" : "#" + (i + 1); }
        }
    }
}
