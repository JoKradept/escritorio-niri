pragma Singleton

import QtQuick
import Quickshell

// Colores, fuentes y medidas compartidas por todos los modulos.
// Paleta de osu! (OverlayColourProvider, tono 200): fondos con saturacion 10 % y luz 10-40 %.
// Medida tambien en una captura del juego. Aviso de licencia (MIT): nucleo/LICENCIA-osu.txt
Singleton {
    // Tono de toda la UI (ajustes > Aspecto). Los colores de abajo estan escritos para 200, el de fabrica: con otro,
    // giran juntos y siguen combinando. Exito, aviso, peligro y las categorias no cambian: significan algo.
    readonly property real tono: Preferencias.leer("aspecto.tono", 200)
    readonly property real intensidad: Preferencias.leer("aspecto.intensidad", 1)      // cuanto color llevan los grises
    function girar(c) { return tenir(c, 1); }
    function gris(c) { return tenir(c, intensidad); }
    function tenir(c, fuerza) {
        const q = Qt.color(c);
        if ((tono === 200 && fuerza === 1) || q.hslSaturation === 0) return q;
        return Qt.hsla((((q.hslHue + (tono - 200) / 360) % 1) + 1) % 1, Math.min(1, q.hslSaturation * fuerza), q.hslLightness, q.a);
    }

    // Color liso del fondo de pantalla (ajustes > Fondo): sin tono propio, sigue al de la UI.
    readonly property color fondoColor: Qt.hsla((Preferencias.leer("fondo.tono", tono) % 360) / 360, 0.3, Preferencias.leer("fondo.claridad", 0.15), 1)

    readonly property color fondo: gris("#22272a")
    readonly property color fondoAlto: gris("#171a1c")
    readonly property color superficie: gris("#394246")
    readonly property color superficie2: gris("#454f54")
    readonly property color fondoMedio: gris("#2e3538")   // entre fondo y superficie: buscador, tarjetas
    readonly property color fondoGrupo: gris("#2e3538")   // paneles de ajustes
    // Renglones de los paneles de la barra (FormControlBackground de osu!): quietos, con el raton encima y su orilla.
    readonly property color renglon: gris("#2a3033")
    readonly property color renglonEncima: gris("#29363d")
    readonly property color renglonOrilla: girar("#4c90b2")
    readonly property color borde: gris("#5c6970")
    readonly property color texto: "#ffffff"
    readonly property color contenido: gris("#dbe8f0")    // texto de apoyo sobre las fichas (Content2)
    readonly property color textoSuave: gris("#b8d1e0")
    readonly property color textoTenue: gris("#8f9ca3")
    readonly property color acento: girar("#66ccff")
    readonly property color exito: "#88da20"
    readonly property color aviso: "#ffd966"
    readonly property color peligro: "#ff6666"
    readonly property color velo: "#d0000000"
    // Cuanto se oscurece lo de atras de cada menu ("barra.sombra"...): 0 nada, 1 como osu!. Ver AjusteSombra.
    function sombra(clave) { return Preferencias.leer(clave, 1); }
    function velar(a, clave) { return Qt.rgba(0, 0, 0, Math.min(1, a * sombra(clave))); }

    // Colores de categoria (encabezados de columna, botones destacados), estilo osu!.
    readonly property color amarillo: "#ffd966"
    readonly property color lima: "#b3ff66"
    readonly property color rojo: "#ff6666"
    readonly property color azul: girar("#66ccff")
    readonly property color rosa: "#ff66ab"
    readonly property color morado: girar("#8c66ff")
    readonly property color naranja: "#ff9966"
    readonly property color textoSobreColor: gris("#171a1c")   // texto encima de un color vivo

    // Quicksand retocada: la letra libre mas parecida a Torus, la de osu! (ver nucleo/fuentes/LEEME.md).
    readonly property string fuente: Preferencias.leer("aspecto.letra", "") || letra.name     // ajustes > Tamaño
    readonly property string fuenteRango: letraRango.name      // letras de rango: S, A, B...
    readonly property string fuenteCifras: letraCifras.name    // numeros de ancho fijo
    FontLoader { id: letra; source: "fuentes/Redonda-Regular.ttf" }
    FontLoader { source: "fuentes/Redonda-Light.ttf" }
    FontLoader { source: "fuentes/Redonda-Medium.ttf" }
    FontLoader { source: "fuentes/Redonda-SemiBold.ttf" }
    FontLoader { source: "fuentes/Redonda-Bold.ttf" }
    FontLoader { source: "fuentes/Redonda-Black.ttf" }
    FontLoader { id: letraCifras; source: "fuentes/Redonda-Cifras.ttf" }
    FontLoader { id: letraRango; source: "fuentes/Michroma.ttf" }
    // Tamano de Quicksand que se ve igual que uno de Torus en el codigo de osu!.
    function letraOsu(n) { return n * 0.84; }
    readonly property string fuenteIconos: "JetBrainsMono Nerd Font Mono"   // variante Mono: todos los iconos del mismo ancho
    // La variante Mono encoge los iconos al ancho de una letra; esto les devuelve su tamano.
    readonly property real escalaIconos: 1.45

    // La barra de arriba mide 40 de los 810 de alto de osu!, igual en la barra de tareas y en el menu.
    // En una pantalla angosta manda el ancho, para que quepa todo.
    function escalaBarra(pantalla) { return pantalla ? Math.min(pantalla.height / 810, pantalla.width / 1440) : 1; }
    function altoBarra(pantalla) { return Math.round(40 * escalaBarra(pantalla)); }

    readonly property int radio: 14
    readonly property int radioChico: 8
    readonly property int radioForma: 8
    // Inclinacion de botones, chips, listas... (0 = rectos; 0.2 = estilo osu!)
    readonly property real inclinacion: 0.2
    // Elegido / activo al estilo de las fichas de osu!: relleno translucido + borde brillante.
    readonly property real fichaRelleno: 0.20
    readonly property real fichaBorde: 1.5
    readonly property int espacio: 12
    readonly property int animacion: 140
    readonly property int anchoEtiqueta: 110

    // Tipos de texto (los usa Texto.qml).
    readonly property var tipos: ({
        titulo:    { tam: 20, peso: Font.DemiBold, tono: texto },
        subtitulo: { tam: 15, peso: Font.DemiBold, tono: texto },
        cuerpo:    { tam: 14, peso: Font.Normal,   tono: texto },
        etiqueta:  { tam: 13, peso: Font.Normal,   tono: textoSuave },
        detalle:   { tam: 12, peso: Font.Normal,   tono: textoTenue },
        control:   { tam: 13, peso: Font.Normal,   tono: texto },
        boton:     { tam: 13, peso: Font.Medium,   tono: texto },
        mini:      { tam: 11, peso: Font.Medium,   tono: textoSuave },
        seccion:   { tam: 12, peso: Font.Black,    tono: texto },
        columna:   { tam: 15, peso: Font.DemiBold, tono: textoSobreColor },
        opcion:    { tam: 15, peso: Font.DemiBold, tono: texto },
        codigo:    { tam: 9,  peso: Font.Black,    tono: textoTenue },
        gigante:   { tam: 56, peso: Font.Bold,     tono: texto }
    })
    // Tamanos de icono (los usa Icono.qml).
    readonly property var iconos: ({ chico: 14, normal: 16, grande: 20, titulo: 24, enorme: 32, gigante: 44 })

    // Hueco estandar entre un contenedor y lo que lleva pegado adentro.
    readonly property int hueco: 4
    // Relieve estilo osu! (botones alternables, selectores): capa de afuera con degradado
    // que se aclara abajo y capa de adentro este hueco mas chica.
    readonly property real huecoRelieve: 1.5
    readonly property int huecoColumna: 8    // hueco parejo dentro de las columnas (Seccion)
    // Pildora del interruptor tipo osu!; la agarradera del deslizador pildora mide lo mismo.
    readonly property real anchoPildora: 62
    readonly property real altoPildora: 18
    function degradadoRelieve(encima) { return Qt.lighter(borde, encima ? 1.2 : 1); }
    // Redondeo de algo que va dentro de otra cosa: radio de afuera menos el hueco.
    // Si el hueco es igual o mayor que el radio, ya no esta "pegado": conserva el suyo.
    function radioDentro(fuera, hueco) {
        return hueco >= fuera ? radioForma : Math.max(2, fuera - hueco);
    }

    // Da a cada hijo de `fila` que tenga `radio` el redondeo segun su hueco real con el
    // contenedor (alto del contenedor menos el del hijo, entre dos).
    function heredarRadio(fila, radioFuera, altoFuera) {
        for (const hijo of fila.children) {
            if (hijo.radio === undefined) continue;
            hijo.radio = Qt.binding(() => radioDentro(radioFuera(), (altoFuera() - hijo.height) / 2));
        }
    }

    // Color de texto legible sobre un fondo `c`: oscuro si es claro, blanco si es oscuro.
    // Icono de la bateria segun su carga (0 a 1).
    function pila(p, enchufada) {
        if (enchufada) return "󰂄";
        return ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"][Math.max(0, Math.min(10, Math.round(p * 10)))];
    }
    function sobre(c) {
        const l = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        return l > 0.6 ? textoSobreColor : "#ffffff";
    }

    // Color de las estrellas de osu! para una dificultad (0 a 9): azul, verde, rojo, rosa, morado, azul marino.
    readonly property var estrellas: [[0, "#4290fb"], [1.25, "#4fc0ff"], [2, "#4fffd5"], [2.5, "#7cff4f"], [3.3, "#f6f05c"],
                                      [4.2, "#ff8068"], [4.9, "#ff4e6f"], [5.8, "#c645b8"], [6.7, "#6563de"], [7.7, "#18158e"]]
    function estrella(v) {
        const c = estrellas;
        if (v <= 0) return Qt.color(c[0][1]);
        for (let i = 1; i < c.length; i++) {
            if (v > c[i][0]) continue;
            const a = Qt.color(c[i - 1][1]), b = Qt.color(c[i][1]), t = (v - c[i - 1][0]) / (c[i][0] - c[i - 1][0]);
            return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
        }
        return Qt.color(c[c.length - 1][1]);
    }
    // Colores de los rangos de osu!.
    readonly property var rangos: ({ X: "#de31ae", S: "#02b5c3", A: "#88da20", B: "#e3b130", C: "#ff8e5d", D: "#ff5a5a" })

    // Aclarar y oscurecer como osu! (Lighten y Darken), y una mezcla.
    function claro(c, n) { const q = Qt.color(c); return Qt.rgba(Math.min(1, q.r * (1 + n)), Math.min(1, q.g * (1 + n)), Math.min(1, q.b * (1 + n)), q.a); }
    function oscuro(c, n) { const q = Qt.color(c); return Qt.rgba(q.r / (1 + n), q.g / (1 + n), q.b / (1 + n), q.a); }
    function mezcla(c, d, n) { const q = Qt.color(c), w = Qt.color(d); return Qt.rgba(q.r + (w.r - q.r) * n, q.g + (w.g - q.g) * n, q.b + (w.b - q.b) * n, 1); }
    function alfa(c, a) {
        // Acepta tambien texto ("#ffffff"): sin convertir, c.r/g/b no existen y sale negro.
        const k = typeof c === "string" ? Qt.lighter(c, 1.0) : c;
        return Qt.rgba(k.r, k.g, k.b, a);
    }

    // Teclado de los controles que se pulsan (ver Enfoque): Enter o Espacio = `accion`;
    // flechas arriba/abajo = al control anterior/siguiente (como Shift+Tab / Tab);
    // izquierda/derecha = `lados(-1 | 1)` si el control tiene opciones (Segmentos, Pestanas).
    function tecla(e, item, accion, lados) {
        const k = e.key;
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (accion) { if (item.suena !== true) Sonidos.clic(); accion(); }
            e.accepted = true;
        } else if (k === Qt.Key_Down || k === Qt.Key_Up) {
            const otro = item.nextItemInFocusChain(k === Qt.Key_Down);
            if (otro) otro.forceActiveFocus(k === Qt.Key_Down ? Qt.TabFocusReason : Qt.BacktabFocusReason);
            e.accepted = true;
        } else if (lados && (k === Qt.Key_Left || k === Qt.Key_Right)) {
            lados(k === Qt.Key_Left ? -1 : 1);
            e.accepted = true;
        }
    }
    // El valor de al lado en una lista de opciones [{ valor }] (para `lados`).
    function vecino(opciones, valor, paso) {
        if (!opciones || opciones.length === 0) return valor;
        const i = opciones.findIndex(o => o.valor === valor);
        return opciones[Math.max(0, Math.min(opciones.length - 1, (i < 0 ? 0 : i) + paso))].valor;
    }
}
