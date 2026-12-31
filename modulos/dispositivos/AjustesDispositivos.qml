import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo
import "kdl.js" as Kdl

// Teclado, ratón, touchpad, tableta y luz nocturna.
Scope {
    id: ajustes

    Component.onCompleted: {
        Secciones.registrar("luz", 25, bloqueLuz, "dispositivos", "Luz nocturna", "󰖔");
        Secciones.registrar("teclado", 30, bloqueTeclado, "dispositivos", "Teclado", "󰌌");
        Secciones.registrar("raton", 40, bloqueRaton, "dispositivos", "Ratón", "󰍽");
        mirar();
        antes = Preferencias.valores;
        aplicarLuz();
    }
    Component.onDestruction: ["luz", "teclado", "raton", "touchpad", "tableta"].forEach(s => Secciones.quitar(s))

    // ---- el equipo: se lee al abrir los ajustes
    property var equipo: null
    readonly property var hay: equipo ? equipo.aparatos : ({})
    function mirar() { lector.running = true; }
    // Sin el aparato, ni la seccion ni su renglon del indice.
    onHayChanged: {
        const esta = n => Secciones.lista.some(s => s.nombre === n);
        if (hay.touchpad === true && !esta("touchpad")) Secciones.registrar("touchpad", 50, bloqueTouchpad, "dispositivos", "Touchpad", "󰟸");
        if ((hay.tableta === true || hay.tactil === true) && !esta("tableta")) Secciones.registrar("tableta", 60, bloqueTableta, "dispositivos", "Tableta", "󰓶");
    }
    Process {
        id: lector
        command: ["python3", Quickshell.shellPath("modulos/dispositivos/dispositivos.py")]
        stdout: StdioCollector { onStreamFinished: { try { ajustes.equipo = JSON.parse(text); } catch (e) {} } }
    }

    // ---- niri: se escribe solo cuando cambia algo de lo mio (tambien al importar o restablecer)
    property var antes: null             // se llena al arrancar, sin ligarlo
    Connections {
        target: Preferencias
        function onValoresChanged() {
            const a = ajustes.antes;
            ajustes.antes = Preferencias.valores;
            if (!NiriAjustes.leido) return;
            const s = ajustes.equipo?.sistema;
            const t = Kdl.generar(Preferencias.valores, NiriAjustes.valores, s);
            if (t !== Kdl.generar(a, NiriAjustes.valores, s)) NiriAjustes.escribir("entrada", t);
        }
    }

    // ---- teclado
    readonly property var xkb: Kdl.xkbBase(NiriAjustes.valores, equipo?.sistema)
    readonly property bool conTeclado: NiriAjustes.leido && equipo !== null && xkb.file === ""
    readonly property var deFabrica: Kdl.lista(xkb)
    readonly property var distribuciones: Preferencias.leer("teclado.distribuciones", deFabrica)
    function nombreDe(e) { const v = e.d + "|" + e.v; return equipo?.distribuciones.find(x => x.valor === v)?.texto ?? (e.d + " " + e.v).trim(); }
    function ponerLista(l) { Preferencias.poner("teclado.distribuciones", JSON.stringify(l) === JSON.stringify(deFabrica) ? undefined : l); }
    function agregar(v) { const [d, variante] = v.split("|"); ponerLista(distribuciones.concat([{ d: d, v: variante }])); }
    function quitarEn(i) { ponerLista(distribuciones.filter((e, j) => j !== i)); }
    function subir(i) { const l = distribuciones.slice(); l.splice(i - 1, 2, l[i], l[i - 1]); ponerLista(l); }
    // Las opciones xkb: cada lista cambia solo las de su grupo y las demas se conservan.
    function opcionFabrica(grupo) { return Kdl.opcionDe(xkb.options, grupo); }
    function opcion(grupo) { return Preferencias.leer("teclado." + grupo, opcionFabrica(grupo)); }
    function ponerOpcion(grupo, v) { Preferencias.poner("teclado." + grupo, v === opcionFabrica(grupo) ? undefined : v); }
    // Si tienes puesta una que no esta en la lista, sale como "Otra".
    function conLaTuya(lista, v) { return lista.some(o => o.valor === v) ? lista : lista.concat([{ valor: v, texto: "Otra (" + v + ")" }]); }
    function teclado(clave, fabrica) { return Preferencias.leer("teclado." + clave, NiriAjustes.base(clave === "retraso" ? "input.keyboard.repeat-delay" : "input.keyboard.repeat-rate", fabrica)); }
    function ponerTeclado(clave, nodo, fabrica, v) { Preferencias.poner("teclado." + clave, v === NiriAjustes.base("input.keyboard." + nodo, fabrica) ? undefined : v); }

    // ---- luz nocturna: wlsunset corre solo mientras este prendida y muere con la UI
    readonly property string modoLuz: Preferencias.leer("luz.modo", "no")
    readonly property int noche: Preferencias.leer("luz.noche", 4000)
    readonly property int dia: Math.max(noche + 100, Preferencias.leer("luz.dia", 6500))
    readonly property var ordenLuz: {
        if (modoLuz === "no") return [];
        // Siempre: dia y noche casi iguales, asi la hora no importa (wlsunset exige dia > noche).
        const horario = modoLuz === "horario";
        return ["setpriv", "--pdeathsig", "TERM", "wlsunset", "-t", "" + noche, "-T", "" + (horario ? dia : noche + 1),
                "-S", horario ? Preferencias.leer("luz.fin", "07:00") : "00:00", "-s", horario ? Preferencias.leer("luz.inicio", "20:00") : "23:59",
                "-d", horario ? "900" : "1"];
    }
    property string puesta: "[]"
    onOrdenLuzChanged: juntaLuz.restart()
    Timer { id: juntaLuz; interval: 500; onTriggered: ajustes.aplicarLuz() }     // al arrastrar, un solo reinicio
    function aplicarLuz() {
        const t = JSON.stringify(ordenLuz);
        if (t === puesta) return;
        if (luz.running) { luz.running = false; return; }       // sigue en onExited
        puesta = t;
        if (ordenLuz.length > 0) { luz.command = ordenLuz; luz.running = true; }
    }
    Process { id: luz; onExited: ajustes.aplicarLuz() }

    // ---- piezas
    component Si: AjusteInterruptor {
        property string clave
        property bool deNiri: false
        property bool disponible: true
        activo: Valores.valor(clave, deNiri) !== false
        predeterminado: Valores.fabrica(clave, deNiri) !== false
        onCambiado: v => Valores.poner(clave, deNiri, v)
    }
    component Acelera: AjusteInterruptor {
        property string aparato
        property bool disponible: true
        etiqueta: "Aceleración del puntero"
        detalle: "Si mueves rápido, el puntero avanza más"
        palabras: "acceleration accel profile flat adaptive plano"
        activo: Valores.valor(aparato + ".accel-profile", "adaptive") !== "flat"
        predeterminado: Valores.fabrica(aparato + ".accel-profile", "adaptive") !== "flat"
        onCambiado: v => Valores.poner(aparato + ".accel-profile", "adaptive", v ? "adaptive" : "flat")
    }
    component Velocidad: Ajuste {
        property string aparato
        property bool disponible: true
        Layout.fillWidth: true
        parteBarra: 0.6
        etiqueta: "Velocidad"
        palabras: "sensibilidad del puntero cursor speed sensitivity accel"
        minimo: -1; maximo: 1; paso: 0.05
        valor: Valores.valor(aparato + ".accel-speed", 0)
        predeterminado: Valores.fabrica(aparato + ".accel-speed", 0)
        textoValor: (valor > 0.001 ? "+" : "") + Math.round(valor * 100) + "%"
        onMovido: v => Valores.poner(aparato + ".accel-speed", 0, Math.round(v * 100) / 100)
    }
    component Rueda: Ajuste {
        property string aparato
        property bool disponible: true
        function numero(x) { return typeof x === "number" ? x : 1; }
        Layout.fillWidth: true
        parteBarra: 0.6
        palabras: "scroll speed factor desplazamiento velocidad"
        minimo: 0.1; maximo: 3; paso: 0.1
        valor: numero(Valores.valor(aparato + ".scroll-factor", 1))
        predeterminado: numero(Valores.fabrica(aparato + ".scroll-factor", 1))
        textoValor: valor.toFixed(1) + "×"
        onMovido: v => Valores.poner(aparato + ".scroll-factor", 1, Math.round(v * 10) / 10)
    }
    component Lista: Selector {
        property bool disponible: true
        Layout.fillWidth: true
        Layout.bottomMargin: empuje
        listaRecta: true
    }

    Component {
        id: bloqueLuz
        Bloque {
            Component.onCompleted: ajustes.mirar()
            Apartado {
                id: apartadoLuz
                titulo: "Luz nocturna"
                icono: "󰖔"
                readonly property bool lista: ajustes.equipo?.wlsunset === true
                readonly property bool horario: lista && ajustes.modoLuz === "horario"
                AjusteNota {
                    visible: ajustes.equipo !== null && !apartadoLuz.lista
                    text: "Para usar la luz nocturna, instala wlsunset. Después vuelve a abrir los ajustes."
                }
                Lista {
                    disponible: apartadoLuz.lista
                    etiqueta: "Luz cálida"
                    palabras: "night light nocturna filtro azul redshift wlsunset gammastep"
                    opciones: [{ valor: "no", texto: "Apagada" }, { valor: "siempre", texto: "Siempre" }, { valor: "horario", texto: "Por horario" }]
                    valor: ajustes.modoLuz
                    predeterminado: "no"
                    onElegido: v => Preferencias.poner("luz.modo", v === "no" ? undefined : v)
                }
                Ajuste {
                    property bool disponible: apartadoLuz.lista && ajustes.modoLuz !== "no"
                    Layout.fillWidth: true
                    parteBarra: 0.6
                    etiqueta: "Noche"
                    palabras: "temperatura de noche color temperature kelvin calida night"
                    minimo: 2500; maximo: 6000; paso: 100
                    valor: ajustes.noche
                    predeterminado: 4000
                    textoValor: valor + " K"
                    onMovido: v => Preferencias.poner("luz.noche", v === 4000 ? undefined : Math.round(v))
                }
                Ajuste {
                    property bool disponible: apartadoLuz.horario
                    Layout.fillWidth: true
                    parteBarra: 0.6
                    etiqueta: "Día"
                    palabras: "temperatura de día color temperature kelvin day"
                    minimo: 4000; maximo: 6500; paso: 100
                    valor: ajustes.dia
                    predeterminado: 6500
                    textoValor: valor + " K"
                    onMovido: v => Preferencias.poner("luz.dia", v === 6500 ? undefined : Math.round(v))
                }
                // La noche empieza despues de mediodia y termina antes: wlsunset no acepta otra cosa.
                Lista {
                    disponible: apartadoLuz.horario
                    etiqueta: "Empieza a las"
                    palabras: "horario hora inicio schedule sunset atardecer"
                    opciones: ajustes.horas(12)
                    valor: Preferencias.leer("luz.inicio", "20:00")
                    predeterminado: "20:00"
                    onElegido: v => Preferencias.poner("luz.inicio", v === "20:00" ? undefined : v)
                }
                Lista {
                    disponible: apartadoLuz.horario
                    etiqueta: "Termina a las"
                    palabras: "horario hora fin schedule sunrise amanecer"
                    opciones: ajustes.horas(0)
                    valor: Preferencias.leer("luz.fin", "07:00")
                    predeterminado: "07:00"
                    onElegido: v => Preferencias.poner("luz.fin", v === "07:00" ? undefined : v)
                }
            }
        }
    }
    function horas(desde) {
        const l = [];
        for (let i = 0; i < 24; i++) {
            const t = String(desde + Math.floor(i / 2)).padStart(2, "0") + (i % 2 ? ":30" : ":00");
            l.push({ valor: t, texto: t });
        }
        return l;
    }

    Component {
        id: bloqueTeclado
        Bloque {
            Component.onCompleted: ajustes.mirar()
            Apartado {
                titulo: "Teclado"
                icono: "󰌌"
                AjusteNota {
                    visible: ajustes.conTeclado && !ajustes.xkb.propia && !["distribuciones", "cambio", "mayus", "componer"].some(k => Preferencias.cambiada("teclado." + k))
                    text: "Usas la distribución del sistema (localectl). Si cambias algo aquí, manda lo de aquí. Para volver, restablece lo que cambiaste."
                }
                AjusteNota {
                    visible: ajustes.xkb.file !== ""
                    text: "Tu config.kdl usa un archivo de teclado propio. La distribución se cambia en ese archivo."
                }
                Repeater {
                    model: ajustes.conTeclado ? ajustes.distribuciones : []
                    AjusteBoton {
                        required property var modelData
                        required property int index
                        etiqueta: ajustes.nombreDe(modelData)
                        detalle: index === 0 ? "Distribución principal" : ""
                        palabras: "distribucion idioma layout keyboard"
                        textoAntes: index > 0 ? "Subir" : ""
                        texto: ajustes.distribuciones.length > 1 ? "Quitar" : ""
                        onAntes: ajustes.subir(index)
                        onPulsado: ajustes.quitarEn(index)
                    }
                }
                Lista {
                    disponible: ajustes.conTeclado && ajustes.distribuciones.length < 4
                    etiqueta: "Agregar distribución (escribe para buscar)"
                    palabras: "idioma layout keyboard variante dvorak colemak latam"
                    opciones: ajustes.equipo?.distribuciones ?? []
                    valor: ""
                    onElegido: v => ajustes.agregar(v)
                }
                AjusteBoton {
                    property bool disponible: Preferencias.cambiada("teclado.distribuciones")
                    etiqueta: "Distribuciones de antes"
                    palabras: "restablecer layout reset"
                    texto: "Restablecer"
                    onPulsado: Preferencias.poner("teclado.distribuciones", undefined)
                }
                Lista {
                    disponible: ajustes.conTeclado && ajustes.distribuciones.length > 1
                    etiqueta: "Tecla para cambiar de distribución"
                    palabras: "switch layout toggle grp idioma"
                    opciones: ajustes.conLaTuya([
                        { valor: "", texto: "Ninguna" }, { valor: "grp:win_space_toggle", texto: "Super + Espacio" },
                        { valor: "grp:alt_shift_toggle", texto: "Alt + Shift" }, { valor: "grp:ctrl_shift_toggle", texto: "Ctrl + Shift" },
                        { valor: "grp:alts_toggle", texto: "Las dos teclas Alt" }, { valor: "grp:shifts_toggle", texto: "Las dos teclas Shift" },
                        { valor: "grp:toggle", texto: "Alt derecha" }, { valor: "grp:caps_toggle", texto: "Bloq Mayús" },
                        { valor: "grp:menu_toggle", texto: "Tecla Menú" }], valor)
                    valor: ajustes.opcion("cambio")
                    predeterminado: ajustes.opcionFabrica("cambio")
                    onElegido: v => ajustes.ponerOpcion("cambio", v)
                }
                AjusteInterruptor {
                    property bool disponible: NiriAjustes.leido && ajustes.distribuciones.length > 1
                    readonly property bool fabrica: NiriAjustes.base("input.keyboard.track-layout", "global") === "window"
                    etiqueta: "Distribución por ventana"
                    detalle: "Cada ventana recuerda la suya"
                    palabras: "track layout per window"
                    activo: Preferencias.leer("teclado.porVentana", fabrica)
                    predeterminado: fabrica
                    onCambiado: v => Preferencias.poner("teclado.porVentana", v === fabrica ? undefined : v)
                }
                Lista {
                    disponible: ajustes.conTeclado
                    etiqueta: "Bloq Mayús"
                    palabras: "caps lock mayusculas escape control nocaps"
                    opciones: ajustes.conLaTuya([
                        { valor: "", texto: "Normal" }, { valor: "caps:escape", texto: "Es otra tecla Escape" },
                        { valor: "ctrl:nocaps", texto: "Es otra tecla Control" }, { valor: "caps:swapescape", texto: "Intercambiar con Escape" }], valor)
                    valor: ajustes.opcion("mayus")
                    predeterminado: ajustes.opcionFabrica("mayus")
                    onElegido: v => ajustes.ponerOpcion("mayus", v)
                }
                Lista {
                    disponible: ajustes.conTeclado
                    etiqueta: "Tecla Componer"
                    palabras: "compose acentos simbolos"
                    opciones: ajustes.conLaTuya([
                        { valor: "", texto: "Ninguna" }, { valor: "compose:ralt", texto: "Alt derecha" },
                        { valor: "compose:rctrl", texto: "Control derecha" }, { valor: "compose:rwin", texto: "Super derecha" },
                        { valor: "compose:menu", texto: "Tecla Menú" }, { valor: "compose:caps", texto: "Bloq Mayús" },
                        { valor: "compose:prsc", texto: "Impr Pant" }], valor)
                    valor: ajustes.opcion("componer")
                    predeterminado: ajustes.opcionFabrica("componer")
                    onElegido: v => ajustes.ponerOpcion("componer", v)
                }
                Ajuste {
                    property bool disponible: NiriAjustes.leido
                    Layout.fillWidth: true
                    parteBarra: 0.6
                    etiqueta: "Espera"
                    palabras: "espera antes de repetir tecla repeat delay retraso repeticion"
                    minimo: 150; maximo: 1000; paso: 10
                    valor: ajustes.teclado("retraso", 600)
                    predeterminado: NiriAjustes.base("input.keyboard.repeat-delay", 600)
                    textoValor: valor + " ms"
                    onMovido: v => ajustes.ponerTeclado("retraso", "repeat-delay", 600, Math.round(v))
                }
                Ajuste {
                    property bool disponible: NiriAjustes.leido
                    Layout.fillWidth: true
                    parteBarra: 0.6
                    etiqueta: "Repetición"
                    palabras: "velocidad de repeticion tecla repeat rate"
                    minimo: 1; maximo: 80; paso: 1
                    valor: ajustes.teclado("ritmo", 25)
                    predeterminado: NiriAjustes.base("input.keyboard.repeat-rate", 25)
                    textoValor: valor + " por s"
                    onMovido: v => ajustes.ponerTeclado("ritmo", "repeat-rate", 25, Math.round(v))
                }
                AjusteInterruptor {
                    property bool disponible: NiriAjustes.leido
                    readonly property bool fabrica: NiriAjustes.base("input.keyboard.numlock", false) !== false
                    etiqueta: "Bloq Num al iniciar"
                    palabras: "numlock numeros teclado numerico"
                    activo: Preferencias.leer("teclado.bloqNum", fabrica)
                    predeterminado: fabrica
                    onCambiado: v => Preferencias.poner("teclado.bloqNum", v === fabrica ? undefined : v)
                }
                AjusteTexto {
                    property string escrito: ""
                    etiqueta: "Probar el teclado"
                    palabras: "test prueba escribir"
                    pista: "escribe aquí"
                    anchoCampo: 240
                    valor: escrito
                    onCambiado: v => escrito = v
                }
            }
        }
    }

    Component {
        id: bloqueRaton
        Bloque {
            Component.onCompleted: ajustes.mirar()
            Apartado {
                titulo: "Ratón"
                icono: "󰍽"
                Velocidad { aparato: "raton"; disponible: NiriAjustes.leido }
                Acelera { aparato: "raton"; disponible: NiriAjustes.leido }
                Si { clave: "raton.natural-scroll"; disponible: NiriAjustes.leido; etiqueta: "Desplazamiento natural"; palabras: "natural scroll invertir rueda" }
                Rueda { aparato: "raton"; disponible: NiriAjustes.leido; etiqueta: "Rueda" }
                Si { clave: "raton.left-handed"; disponible: NiriAjustes.leido; etiqueta: "Ratón para zurdos"; palabras: "left handed botones" }
                Si { clave: "raton.middle-emulation"; disponible: NiriAjustes.leido; etiqueta: "Clic medio con los dos botones"; palabras: "middle emulation central" }
                AjusteInterruptor {
                    id: conBoton
                    property bool disponible: NiriAjustes.leido
                    etiqueta: "Desplazar con un botón"
                    detalle: "Deja presionado el botón y mueve el ratón"
                    palabras: "scroll method button down"
                    activo: Valores.valor("raton.scroll-method", "") === "on-button-down"
                    predeterminado: Valores.fabrica("raton.scroll-method", "") === "on-button-down"
                    onCambiado: v => {
                        Valores.poner("raton.scroll-method", "", v ? "on-button-down" : "");
                        // niri no dice que boton usa si no se escribe: el central.
                        Preferencias.poner("raton.scroll-button", v && !NiriAjustes.tiene("input.mouse.scroll-button") ? 274 : undefined);
                    }
                }
                Lista {
                    disponible: conBoton.disponible && conBoton.activo
                    etiqueta: "Botón para desplazar"
                    palabras: "scroll button"
                    opciones: [{ valor: 274, texto: "Central" }, { valor: 275, texto: "Lateral de atrás" }, { valor: 276, texto: "Lateral de adelante" }]
                    valor: Valores.valor("raton.scroll-button", 274)
                    onElegido: v => Preferencias.poner("raton.scroll-button", v)
                }
                Si { clave: "raton.scroll-button-lock"; disponible: conBoton.disponible && conBoton.activo; etiqueta: "Sin mantener el botón"; palabras: "scroll lock"; detalle: "Un clic empieza y otro termina" }
            }
            Apartado {
                parte: true
                disponible: ajustes.hay.trackpoint === true
                titulo: "Trackpoint"
                icono: "󰇀"
                AjusteInterruptor {
                    property bool disponible: NiriAjustes.leido
                    etiqueta: "Trackpoint encendido"
                    palabras: "apagar desactivar"
                    activo: Valores.valor("trackpoint.off", false) !== true
                    predeterminado: Valores.fabrica("trackpoint.off", false) !== true
                    onCambiado: v => Valores.poner("trackpoint.off", false, !v)
                }
                Velocidad { aparato: "trackpoint"; disponible: NiriAjustes.leido }
                Acelera { aparato: "trackpoint"; disponible: NiriAjustes.leido }
                Si { clave: "trackpoint.natural-scroll"; disponible: NiriAjustes.leido; etiqueta: "Desplazamiento natural"; palabras: "natural scroll" }
                Si { clave: "trackpoint.left-handed"; disponible: NiriAjustes.leido; etiqueta: "Botones para zurdos"; palabras: "left handed" }
                Si { clave: "trackpoint.middle-emulation"; disponible: NiriAjustes.leido; etiqueta: "Clic medio con los dos botones"; palabras: "middle emulation" }
            }
        }
    }

    Component {
        id: bloqueTouchpad
        Bloque {
            Component.onCompleted: ajustes.mirar()
            Apartado {
                id: apartadoTouch
                disponible: ajustes.hay.touchpad === true
                titulo: "Touchpad"
                icono: "󰟸"
                readonly property bool encendido: Valores.valor("touchpad.off", false) !== true
                readonly property bool usable: NiriAjustes.leido && encendido
                readonly property bool toca: usable && Valores.valor("touchpad.tap", false) === true
                AjusteInterruptor {
                    property bool disponible: NiriAjustes.leido
                    etiqueta: "Touchpad encendido"
                    palabras: "apagar desactivar trackpad panel tactil"
                    activo: apartadoTouch.encendido
                    predeterminado: Valores.fabrica("touchpad.off", false) !== true
                    onCambiado: v => Valores.poner("touchpad.off", false, !v)
                }
                Si { clave: "touchpad.disabled-on-external-mouse"; disponible: apartadoTouch.usable; etiqueta: "Apagarlo si hay un ratón"; palabras: "external mouse" }
                Si { clave: "touchpad.tap"; disponible: apartadoTouch.usable; etiqueta: "Tocar para hacer clic"; palabras: "tap to click" }
                Si { clave: "touchpad.drag"; deNiri: true; disponible: apartadoTouch.toca; etiqueta: "Arrastrar al tocar"; palabras: "tap drag" }
                Si { clave: "touchpad.drag-lock"; disponible: apartadoTouch.toca && Valores.valor("touchpad.drag", true) !== false; etiqueta: "Seguir arrastrando al levantar el dedo"; palabras: "drag lock" }
                Si { clave: "touchpad.dwt"; disponible: apartadoTouch.usable; etiqueta: "Ignorar mientras escribes"; palabras: "dwt disable while typing desactivar al escribir palma" }
                Si { clave: "touchpad.dwtp"; disponible: apartadoTouch.usable && ajustes.hay.trackpoint === true; etiqueta: "Ignorar mientras usas el trackpoint"; palabras: "dwtp" }
                Si { clave: "touchpad.natural-scroll"; disponible: apartadoTouch.usable; etiqueta: "Desplazamiento natural"; palabras: "natural scroll invertir" }
                Lista {
                    disponible: apartadoTouch.usable
                    etiqueta: "Cómo desplazar"
                    palabras: "scroll method two finger edge dos dedos orilla"
                    opciones: ajustes.conLaTuya([{ valor: "", texto: "Lo normal del equipo" }, { valor: "two-finger", texto: "Con dos dedos" }, { valor: "edge", texto: "Por la orilla" }], valor)
                    valor: Valores.valor("touchpad.scroll-method", "")
                    predeterminado: Valores.fabrica("touchpad.scroll-method", "")
                    onElegido: v => Valores.poner("touchpad.scroll-method", "", v)
                }
                Lista {
                    disponible: apartadoTouch.usable
                    etiqueta: "Clic derecho al presionar"
                    palabras: "click method clickfinger button areas tipo de clic dedos"
                    opciones: [{ valor: "", texto: "Lo normal del equipo" }, { valor: "button-areas", texto: "Según la zona que presionas" }, { valor: "clickfinger", texto: "Según cuántos dedos" }]
                    valor: Valores.valor("touchpad.click-method", "")
                    predeterminado: Valores.fabrica("touchpad.click-method", "")
                    onElegido: v => Valores.poner("touchpad.click-method", "", v)
                }
                Velocidad { aparato: "touchpad"; disponible: apartadoTouch.usable }
                Acelera { aparato: "touchpad"; disponible: apartadoTouch.usable }
                Rueda { aparato: "touchpad"; disponible: apartadoTouch.usable; etiqueta: "Desplazamiento" }
                Si { clave: "touchpad.left-handed"; disponible: apartadoTouch.usable; etiqueta: "Touchpad para zurdos"; palabras: "left handed" }
            }
        }
    }

    Component {
        id: bloqueTableta
        Bloque {
            Component.onCompleted: ajustes.mirar()
            Apartado {
                disponible: ajustes.hay.tableta === true || ajustes.hay.tactil === true
                titulo: ajustes.hay.tableta ? "Tableta" : "Pantalla táctil"
                icono: "󰓶"
                Lista {
                    disponible: ajustes.hay.tableta === true && NiriAjustes.leido
                    readonly property string fabrica: NiriAjustes.base("input.tablet.map-to-focused-output", false) ? "*" : NiriAjustes.base("input.tablet.map-to-output", "")
                    etiqueta: "La tableta apunta a"
                    palabras: "tablet map output monitor pantalla wacom"
                    opciones: ajustes.conLaTuya([{ valor: "", texto: "Todas las pantallas" }, { valor: "*", texto: "La pantalla que estás usando" }].concat(ajustes.pantallas), valor)
                    valor: Preferencias.leer("tableta.destino", fabrica)
                    predeterminado: fabrica
                    onElegido: v => Preferencias.poner("tableta.destino", v === fabrica ? undefined : v)
                }
                Ajuste {
                    // Con una calibracion propia en config.kdl no se toca.
                    property bool disponible: ajustes.hay.tableta === true && NiriAjustes.leido && !NiriAjustes.tiene("input.tablet.calibration-matrix")
                    Layout.fillWidth: true
                    parteBarra: 0.6
                    etiqueta: "Área"
                    palabras: "area usada de la tableta area calibration tamano"
                    minimo: 30; maximo: 100; paso: 5
                    valor: Preferencias.leer("tableta.area", 100)
                    predeterminado: 100
                    textoValor: valor === 100 ? "toda" : valor + "% del centro"
                    onMovido: v => Preferencias.poner("tableta.area", v === 100 ? undefined : Math.round(v))
                }
                Si { clave: "tableta.left-handed"; disponible: ajustes.hay.tableta === true && NiriAjustes.leido; etiqueta: "Tableta para zurdos"; palabras: "left handed tablet" }
                Lista {
                    disponible: ajustes.hay.tactil === true && NiriAjustes.leido
                    readonly property string fabrica: NiriAjustes.base("input.touch.map-to-output", "")
                    etiqueta: "La pantalla táctil es"
                    palabras: "touch screen map output monitor"
                    opciones: ajustes.conLaTuya([{ valor: "", texto: "Automático" }].concat(ajustes.pantallas), valor)
                    valor: Preferencias.leer("tactil.destino", fabrica)
                    predeterminado: fabrica
                    onElegido: v => Preferencias.poner("tactil.destino", v === fabrica ? undefined : v)
                }
            }
        }
    }
    readonly property var pantallas: Quickshell.screens.map(s => ({ valor: s.name, texto: s.name }))
}
