import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Zona horaria y hora automatica (timedatectl), idioma y formatos (localectl). El sistema pide la contrasena.
Scope {
    id: yo

    property string zona: ""
    property var zonas: []
    property bool ntp: false
    property bool puedeNtp: false
    property string hora: ""
    property var locales: []        // los generados, sin C ni POSIX
    property var actuales: ({})     // LANG, LC_TIME... como estan
    property string error: ""
    readonly property var formatos: ["LC_TIME", "LC_NUMERIC", "LC_MONETARY", "LC_MEASUREMENT", "LC_PAPER"]
    readonly property var nombres: ({ en_US: "Inglés (Estados Unidos)", en_GB: "Inglés (Reino Unido)", es_MX: "Español (México)",
        es_ES: "Español (España)", es_AR: "Español (Argentina)", es_CO: "Español (Colombia)", es_US: "Español (Estados Unidos)",
        pt_BR: "Portugués (Brasil)", fr_FR: "Francés", de_DE: "Alemán", it_IT: "Italiano", ja_JP: "Japonés" })

    Component.onCompleted: Secciones.registrar("fecha", 50, bloque, "sistema", "Fecha y hora", "󰥔")
    Component.onDestruction: Secciones.quitar("fecha")

    function nombreDe(l) { const n = nombres[l.split(/[.@]/)[0]]; return n ? n + " · " + l : l; }
    function opciones() { return locales.map(l => ({ valor: l, texto: nombreDe(l) })); }
    function leer() { estado.running = true; ahora.running = true; idioma.running = true; generados.running = true; }
    function hacer(que) {
        if (orden.running) return;
        error = "";
        orden.command = que;
        orden.running = true;
    }
    // set-locale reemplaza todo: se mandan tambien las que no cambian.
    function ponerLocale(claves, valor) {
        const d = Object.assign({}, actuales);
        for (const k of claves) d[k] = valor;
        hacer(["localectl", "set-locale"].concat(Object.keys(d).map(k => k + "=" + d[k])));
    }

    Process {
        id: estado
        command: ["timedatectl", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = {};
                for (const l of text.split("\n")) d[l.split("=")[0]] = l.slice(l.indexOf("=") + 1);
                yo.zona = d.Timezone ?? "";
                yo.ntp = d.NTP === "yes";
                yo.puedeNtp = d.CanNTP === "yes";
            }
        }
    }
    Process {
        id: listaZonas
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector { onStreamFinished: yo.zonas = text.split("\n").filter(z => z !== "") }
    }
    // `date` y no Date(): Qt no se entera del cambio de zona.
    Process {
        id: ahora
        command: ["date", "+%d/%m/%Y  %H:%M"]
        stdout: StdioCollector { onStreamFinished: yo.hora = text.trim() }
    }
    Process {
        id: idioma
        command: ["localectl", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = {}, r = /\b(LANG|LANGUAGE|LC_[A-Z_]+)=(\S+)/g;
                let m;
                while ((m = r.exec(text)) !== null) d[m[1]] = m[2];
                yo.actuales = d;
            }
        }
    }
    Process {
        id: generados
        command: ["locale", "-a"]
        stdout: StdioCollector {
            onStreamFinished: yo.locales = text.split("\n").filter(l => l !== "" && !/^(C|POSIX)(\.|$)/.test(l)).map(l => l.replace(/\.utf8/, ".UTF-8"))
        }
    }
    Process {
        id: orden
        stderr: StdioCollector { id: err }
        onExited: codigo => {
            if (codigo !== 0) yo.error = /denied|authenti|authoriz|dismiss|interactive/i.test(err.text) ? "No se cambió: se canceló o faltó tu contraseña"
                                       : "No se cambió: " + (err.text.trim().split("\n").pop() || "no se pudo");
            yo.leer();
        }
    }

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { yo.error = ""; yo.leer(); listaZonas.running = true; }
            Timer { running: true; repeat: true; interval: 5000; onTriggered: ahora.running = true }
            Apartado {
                titulo: "Fecha y hora"
                icono: "󰥔"
                AjusteNota { text: yo.error; visible: text !== ""; tono: Tema.naranja }
                AjusteDato { etiqueta: "Ahora"; valor: yo.hora; palabras: "reloj clock time date" }
                Selector {
                    property bool disponible: yo.zonas.length > 0
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Zona horaria"
                    palabras: "timezone time zone hora region ciudad"
                    opciones: yo.zonas.map(z => ({ valor: z, texto: z.replace(/_/g, " ") }))
                    valor: yo.zona
                    onElegido: v => yo.hacer(["timedatectl", "set-timezone", v])
                }
                AjusteInterruptor {
                    property bool disponible: yo.puedeNtp
                    etiqueta: "Hora automática"
                    detalle: "Se ajusta sola por internet"
                    palabras: "ntp sync sincronizar automatic time reloj"
                    activo: yo.ntp
                    onCambiado: v => yo.hacer(["timedatectl", "set-ntp", v ? "true" : "false"])
                }
            }
            Apartado {
                parte: true
                titulo: "Idioma y formatos"
                icono: "󰗊"
                AjusteDato {
                    property bool disponible: yo.locales.length < 2
                    etiqueta: "Idioma del sistema"
                    valor: yo.nombreDe(yo.actuales.LANG ?? "sin definir")
                    palabras: "language locale lenguaje"
                }
                Selector {
                    property bool disponible: yo.locales.length > 1
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Idioma del sistema"
                    palabras: "language locale lenguaje"
                    opciones: yo.opciones()
                    valor: yo.actuales.LANG ?? ""
                    onElegido: v => yo.ponerLocale(["LANG"], v)
                }
                Selector {
                    property bool disponible: yo.locales.length > 1
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Formato de fecha y números"
                    palabras: "formats region moneda currency LC_TIME"
                    opciones: yo.opciones()
                    valor: yo.actuales.LC_TIME ?? yo.actuales.LANG ?? ""
                    onElegido: v => yo.ponerLocale(yo.formatos, v)
                }
                AjusteNota {
                    text: yo.locales.length > 1 ? "El cambio se aplica al volver a entrar."
                        : "Solo hay un idioma generado. Para otro: quita el # de su línea en /etc/locale.gen y corre «sudo locale-gen»."
                }
            }
        }
    }
}
