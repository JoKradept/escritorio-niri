import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.nucleo

// Tono, tamaño, animaciones, cursor y tema de las otras apps.
Scope {
    id: ajustes

    // ---- guardar: el valor de fabrica no se guarda; lo que niri tambien usa se le escribe.
    function guardar(clave, v, fabrica) { Preferencias.poner(clave, v === fabrica ? undefined : v); }
    readonly property var parteNiri: NiriAspecto      // lo crea: escucha al importar o restablecer
    function conNiri(clave, v, fabrica) { guardar(clave, v, fabrica); NiriAspecto.escribir(); }
    function redondo(v) { return Math.round(v * 100) / 100; }

    // ---- escala de la interfaz: se aplica al reiniciar
    readonly property real escala: Math.max(0.8, Math.min(2, Number(Preferencias.leer("aspecto.escala", 1.2)) || 1.2))
    readonly property real puesta: parseFloat(Quickshell.env("QT_SCALE_FACTOR")) || 1.2
    property string queja: ""
    function lanzarDeNuevo() {
        Quickshell.execDetached([Quickshell.shellPath("nucleo/reiniciar.sh"), "" + Quickshell.processId,
                                 Preferencias.cambiada("aspecto.escala") ? "" + escala : ""]);
    }
    function reiniciar() {
        if (Paneles.grabando) queja = "Hay una grabación en curso. Detenla antes de reiniciar.";
        else grabando.running = true;
    }
    Process {
        id: grabando
        command: ["systemctl", "--user", "-q", "is-active", "escritorio-grabar"]
        onExited: codigo => { if (codigo === 0) ajustes.queja = "Hay una grabación en curso. Detenla antes de reiniciar."; else ajustes.lanzarDeNuevo(); }
    }

    // ---- lo que ven las otras apps: vive en gsettings, se lee al abrir
    property var otras: ({})                // { "gtk-theme": "Adwaita-dark", ... }
    property var listas: ({ cursores: [], temas: [], iconos: [] })
    property string fallo: ""
    property var cola: ({})                 // por clave: al arrastrar, solo lo ultimo
    function leer() { lector.running = true; }
    function poner(clave, v) {
        // El ↺ regresa a lo que habia antes del primer cambio hecho aqui.
        const antes = Object.assign({}, Preferencias.leer("aspecto.antes", {}));
        if (antes[clave] === undefined && otras[clave] !== undefined) antes[clave] = otras[clave];
        if (antes[clave] === v) delete antes[clave];
        Preferencias.poner("aspecto.antes", Object.keys(antes).length ? antes : undefined);
        otras = Object.assign({}, otras, { [clave]: v });
        cola = Object.assign({}, cola, { [clave]: v });
        fallo = "";
        seguir();
    }
    function original(clave) { return Preferencias.leer("aspecto.antes", {})[clave] ?? otras[clave]; }
    function seguir() {
        const clave = Object.keys(cola)[0];
        if (escritor.running || clave === undefined) return;
        const c = Object.assign({}, cola);
        escritor.command = ["gsettings", "set", "org.gnome.desktop.interface", clave, "" + c[clave]];
        delete c[clave];
        cola = c;
        escritor.running = true;
    }
    Process {
        id: escritor
        onExited: codigo => {
            if (codigo !== 0) ajustes.fallo = "No se pudo cambiar. Se ve el valor real.";
            if (Object.keys(ajustes.cola).length) ajustes.seguir();
            else ajustes.leer();
        }
    }
    Process {
        id: lector
        command: ["python3", Quickshell.shellPath("modulos/aspecto/sistema_aspecto.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    ajustes.listas = d;
                    ajustes.otras = d.ajustes;
                } catch (e) {}
            }
        }
    }

    // ---- cursor: lo usan niri (ventanas) y gsettings (apps GTK)
    readonly property string cursorTema: Preferencias.leer("aspecto.cursorTema", NiriAjustes.base("cursor.xcursor-theme", otras["cursor-theme"] ?? "default"))
    readonly property int cursorTamano: Preferencias.leer("aspecto.cursorTamano", NiriAjustes.base("cursor.xcursor-size", otras["cursor-size"] ?? 24))
    function ponerCursor(pref, clave, deNiri, v) {
        // Elegir lo que ya habia borra el ajuste: manda config.kdl otra vez.
        const fabrica = NiriAjustes.base(deNiri, original(clave));
        conNiri(pref, v, fabrica);
        poner(clave, v);
    }

    // Letra de gsettings: "Adwaita Sans 11" (familia y tamano).
    function familia(t) { return ("" + (t ?? "")).replace(/\s+[\d.]+$/, ""); }
    function puntos(t) { const m = /([\d.]+)$/.exec(t ?? ""); return m ? parseFloat(m[1]) : 11; }

    function opciones(lista, actual) {
        return (lista.includes(actual) || !actual ? lista : [actual].concat(lista)).map(x => ({ valor: x, texto: x }));
    }
    readonly property var familias: Qt.fontFamilies()

    Component.onCompleted: {
        Secciones.registrar("aspecto", 10, bloque, "aspecto", "Aspecto", "󰏘");
        // Al entrar a la sesion la UI arranca con la escala de fabrica: si hay otra guardada, se relanza una vez.
        if (Preferencias.cambiada("aspecto.escala") && Math.abs(puesta - escala) > 0.001 && Quickshell.env("ESCRITORIO_ESCALA") !== "" + escala)
            lanzarDeNuevo();
    }
    Component.onDestruction: Secciones.quitar("aspecto")

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { ajustes.queja = ""; ajustes.fallo = ""; ajustes.leer(); }
            Apartado {
                titulo: "Aspecto"
                icono: "󰏘"
                Ajuste {
                    etiqueta: "Tono"
                    palabras: "color tema acento azul morado rosa verde accent hue theme"
                    minimo: 0
                    maximo: 360
                    paso: 5
                    predeterminado: 200
                    valor: Tema.tono
                    textoValor: Math.round(Tema.tono) + "°"
                    tono: Tema.acento
                    onMovido: v => ajustes.conNiri("aspecto.tono", Math.round(v), 200)
                }
                Muestras {
                    tonos: [200, 235, 265, 320, 350, 20, 110, 165]
                    valor: Tema.tono
                    onElegido: t => ajustes.conNiri("aspecto.tono", t, 200)
                }
                Ajuste {
                    etiqueta: "Grises"
                    palabras: "intensidad saturacion fondo gris saturation tint"
                    minimo: 0
                    maximo: 3
                    paso: 0.1
                    predeterminado: 1
                    valor: Tema.intensidad
                    textoValor: Math.round(Tema.intensidad * 100) + "%"
                    onMovido: v => ajustes.guardar("aspecto.intensidad", ajustes.redondo(v), 1)
                }
                AjusteSombra { clave: "ajustes.sombra"; etiqueta: "Fondo oscuro aquí"; parteBarra: 0.5 }
                AjusteSombra { clave: "permisos.sombra"; etiqueta: "Fondo oscuro en permisos"; parteBarra: 0.5; palabras: "contraseña compartir pantalla emparejar oscurecer sombra velo dim backdrop" }
                AjusteInterruptor {
                    etiqueta: "Animaciones"
                    palabras: "movimiento sin animaciones reducir motion animations"
                    predeterminado: true
                    activo: Movimiento.elegida
                    onCambiado: v => ajustes.conNiri("aspecto.animaciones", v, true)
                }
                AjusteInterruptor {
                    property bool disponible: UPower.displayDevice?.isLaptopBattery ?? false
                    etiqueta: "Adornos más lentos con batería"
                    detalle: "Triángulos y destellos gastan menos"
                    palabras: "ahorro fps cuadros battery power"
                    predeterminado: true
                    activo: Preferencias.leer("aspecto.adornosBateria", true)
                    onCambiado: v => Preferencias.poner("aspecto.adornosBateria", v ? undefined : false)
                }
                Ajuste {
                    property bool disponible: Movimiento.elegida
                    etiqueta: "Velocidad"
                    palabras: "rapidez lento rapido speed slowdown"
                    minimo: 0.5
                    maximo: 2
                    paso: 0.1
                    predeterminado: 1
                    valor: Movimiento.velocidad
                    textoValor: Movimiento.velocidad.toFixed(1) + "×"
                    onMovido: v => ajustes.conNiri("aspecto.velocidad", ajustes.redondo(v), 1)
                }
                AjusteNota { text: "Los otros menús tienen su «Fondo oscuro» en su propia sección. Permisos: contraseñas, emparejar y compartir pantalla. El tono y las animaciones también cambian los colores y el movimiento de las ventanas." }
            }
            Apartado {
                parte: true
                titulo: "Tamaño"
                icono: "󰊉"
                Ajuste {
                    etiqueta: "Escala"
                    palabras: "tamaño zoom grande chico dpi scale size"
                    minimo: 80
                    maximo: 200
                    paso: 5
                    predeterminado: 120
                    valor: Math.round(ajustes.escala * 100)
                    textoValor: Math.round(ajustes.escala * 100) + "%"
                    onMovido: v => ajustes.guardar("aspecto.escala", Math.round(v) / 100, 1.2)
                }
                AjusteNota { text: "En una pantalla de 1080p, arriba de 130% algunos paneles no caben." }
                AjusteBoton {
                    etiqueta: "Aplicar la escala"
                    palabras: "reiniciar recargar restart reload"
                    detalle: Math.abs(ajustes.escala - ajustes.puesta) > 0.001 ? "La escala nueva se ve al reiniciar." : ""
                    texto: "Reiniciar la interfaz"
                    onPulsado: ajustes.reiniciar()
                }
                AjusteNota { visible: text !== ""; text: ajustes.queja }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Letra de la interfaz"
                    palabras: "fuente tipografia font"
                    predeterminado: ""
                    opciones: [{ valor: "", texto: "La del escritorio" }].concat(ajustes.familias.map(f => ({ valor: f, texto: f })))
                    valor: Preferencias.leer("aspecto.letra", "")
                    onElegido: v => ajustes.guardar("aspecto.letra", v, "")
                }
                AjusteNota { text: "Los iconos no cambian con la letra." }
            }
            Apartado {
                parte: true
                titulo: "Cursor"
                icono: "󰇀"
                Selector {
                    property bool disponible: ajustes.listas.cursores.length > 0
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Tema del cursor"
                    palabras: "puntero mouse flecha cursor theme pointer"
                    predeterminado: NiriAjustes.base("cursor.xcursor-theme", ajustes.original("cursor-theme"))
                    opciones: ajustes.opciones(ajustes.listas.cursores, ajustes.cursorTema)
                    valor: ajustes.cursorTema
                    onElegido: v => ajustes.ponerCursor("aspecto.cursorTema", "cursor-theme", "cursor.xcursor-theme", v)
                }
                Ajuste {
                    etiqueta: "Tamaño"
                    palabras: "puntero grande cursor size pointer"
                    minimo: 16
                    maximo: 64
                    paso: 4
                    predeterminado: NiriAjustes.base("cursor.xcursor-size", ajustes.original("cursor-size") ?? 24)
                    valor: ajustes.cursorTamano
                    textoValor: ajustes.cursorTamano + " px"
                    onMovido: v => ajustes.ponerCursor("aspecto.cursorTamano", "cursor-size", "cursor.xcursor-size", Math.round(v))
                }
                AjusteInterruptor {
                    readonly property bool fabrica: NiriAjustes.base("cursor.hide-when-typing", false) === true
                    etiqueta: "Ocultar al escribir"
                    palabras: "esconder puntero hide when typing"
                    predeterminado: fabrica
                    activo: Preferencias.leer("aspecto.cursorEscribir", fabrica)
                    onCambiado: v => ajustes.conNiri("aspecto.cursorEscribir", v, fabrica)
                }
                Ajuste {
                    id: quieto
                    readonly property int fabrica: Math.round(NiriAjustes.base("cursor.hide-after-inactive-ms", 0) / 1000)
                    readonly property int segundos: Preferencias.leer("aspecto.cursorQuieto", fabrica)
                    etiqueta: "Ocultar solo"
                    palabras: "esconder puntero inactivo hide after inactive idle"
                    minimo: 0
                    maximo: 30
                    paso: 1
                    predeterminado: fabrica
                    valor: segundos
                    textoValor: segundos === 0 ? "nunca" : "tras " + segundos + " s"
                    onMovido: v => ajustes.conNiri("aspecto.cursorQuieto", Math.round(v), fabrica)
                }
            }
            Apartado {
                id: apps
                parte: true
                titulo: "Otras apps"
                icono: "󰀻"
                readonly property bool hay: ajustes.otras["color-scheme"] !== undefined
                AjusteNota { text: apps.hay ? "Para las apps que siguen el tema del sistema. Algunas lo toman al volver a abrirse." : "Este equipo no tiene gsettings: no hay nada que cambiar aquí." }
                AjusteNota { visible: text !== ""; text: ajustes.fallo }
                Selector {
                    property bool disponible: apps.hay
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Claro u oscuro"
                    palabras: "modo oscuro claro dark light mode color scheme"
                    predeterminado: ajustes.original("color-scheme")
                    opciones: [{ valor: "default", texto: "Que decida cada app" }, { valor: "prefer-dark", texto: "Oscuro" }, { valor: "prefer-light", texto: "Claro" }]
                    valor: ajustes.otras["color-scheme"]
                    onElegido: v => ajustes.poner("color-scheme", v)
                }
                Selector {
                    property bool disponible: apps.hay
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Tema de las apps"
                    palabras: "gtk tema estilo theme"
                    predeterminado: ajustes.original("gtk-theme")
                    opciones: ajustes.opciones(ajustes.listas.temas, ajustes.otras["gtk-theme"])
                    valor: ajustes.otras["gtk-theme"]
                    onElegido: v => ajustes.poner("gtk-theme", v)
                }
                Selector {
                    property bool disponible: apps.hay && ajustes.listas.iconos.length > 0
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Iconos"
                    palabras: "tema de iconos icon theme"
                    predeterminado: ajustes.original("icon-theme")
                    opciones: ajustes.opciones(ajustes.listas.iconos, ajustes.otras["icon-theme"])
                    valor: ajustes.otras["icon-theme"]
                    onElegido: v => ajustes.poner("icon-theme", v)
                }
                Selector {
                    property bool disponible: apps.hay
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Letra de las apps"
                    palabras: "fuente tipografia font"
                    predeterminado: ajustes.familia(ajustes.original("font-name"))
                    opciones: ajustes.opciones(ajustes.familias, ajustes.familia(ajustes.otras["font-name"]))
                    valor: ajustes.familia(ajustes.otras["font-name"])
                    onElegido: v => ajustes.poner("font-name", v + " " + ajustes.puntos(ajustes.otras["font-name"]))
                }
                Ajuste {
                    property bool disponible: apps.hay
                    etiqueta: "Tamaño"
                    palabras: "fuente grande font size texto"
                    minimo: 8
                    maximo: 18
                    paso: 1
                    predeterminado: ajustes.puntos(ajustes.original("font-name"))
                    valor: ajustes.puntos(ajustes.otras["font-name"])
                    textoValor: valor + " pt"
                    onMovido: v => { if (Math.round(v) !== valor) ajustes.poner("font-name", ajustes.familia(ajustes.otras["font-name"]) + " " + Math.round(v)); }
                }
                Selector {
                    property bool disponible: apps.hay
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Suavizado de la letra"
                    palabras: "antialiasing bordes font smoothing"
                    predeterminado: ajustes.original("font-antialiasing")
                    opciones: [{ valor: "grayscale", texto: "Normal (gris)" }, { valor: "rgba", texto: "Subpíxel" }, { valor: "none", texto: "Sin suavizado" }]
                    valor: ajustes.otras["font-antialiasing"]
                    onElegido: v => ajustes.poner("font-antialiasing", v)
                }
                Selector {
                    property bool disponible: apps.hay
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Ajuste de la letra a la pantalla"
                    palabras: "hinting nitidez font"
                    predeterminado: ajustes.original("font-hinting")
                    opciones: [{ valor: "none", texto: "Ninguno" }, { valor: "slight", texto: "Ligero" }, { valor: "medium", texto: "Medio" }, { valor: "full", texto: "Completo" }]
                    valor: ajustes.otras["font-hinting"]
                    onElegido: v => ajustes.poner("font-hinting", v)
                }
            }
        }
    }
}
