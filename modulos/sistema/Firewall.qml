import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// El firewall (ufw) en los ajustes: prenderlo, dejar entrar a programas conocidos y abrir otros puertos. Solo a la red
// local. Cambiar algo pide la contrasena. Lo hace firewall.py.
Scope {
    id: fw

    property var datos: ({ hay: false, prendido: false, reglas: [] })
    property string error: ""
    readonly property bool ocupado: cambia.running
    readonly property var conocidos: [
        { texto: "Teléfono (KDE Connect)", detalle: "Archivos, batería y sus notificaciones", puertos: ["1714:1764/tcp", "1714:1764/udp"], palabras: "celular móvil phone" },
        { texto: "Syncthing", detalle: "Carpetas entre tus aparatos", puertos: ["22000/tcp", "22000/udp", "21027/udp"], palabras: "sincronizar sync" },
        { texto: "Entrar por SSH", detalle: "Otra computadora puede pedir entrar a esta", puertos: ["22/tcp"], palabras: "remoto terminal" }
    ]
    readonly property var abiertos: datos.reglas.filter(r => r.propia).map(r => r.puerto + "/" + r.proto)
    readonly property var otros: {
        const suyos = conocidos.reduce((l, c) => l.concat(c.puertos), []), juntos = {};
        for (const r of datos.reglas) {
            const p = r.puerto + "/" + r.proto;
            if (r.propia && suyos.includes(p)) continue;
            const k = r.puerto + r.propia;
            if (!juntos[k]) juntos[k] = { id: k, puerto: r.puerto, protos: [], puertos: [], propia: r.propia, todos: false };
            juntos[k].protos.push(r.proto.toUpperCase()); juntos[k].puertos.push(p);
            juntos[k].todos = juntos[k].todos || r.de.includes("cualquiera");
        }
        return Object.values(juntos);
    }

    readonly property string guion: Quickshell.shellPath("modulos/sistema/firewall.py")
    function leer() { lee.running = true; }
    function cambiar(...que) { if (ocupado) return; error = ""; cambia.command = ["python3", guion, ...que]; cambia.running = true; }
    Process {
        id: lee
        command: ["python3", fw.guion, "leer"]
        stdout: StdioCollector { onStreamFinished: { try { fw.datos = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: cambia
        stderr: StdioCollector { id: porque }
        onExited: codigo => {
            if (codigo === 126 || codigo === 127) fw.error = "No cambió: se canceló o faltó tu contraseña.";
            else if (codigo !== 0) fw.error = "No cambió: " + (porque.text.trim().split("\n").pop() || "ufw no pudo");
            fw.leer();
        }
    }

    Component.onCompleted: Secciones.registrar("firewall", 30, bloque, "red", "Firewall", "󰒃")
    Component.onDestruction: Secciones.quitar("firewall")

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { fw.error = ""; fw.leer(); }
            Apartado {
                titulo: "Firewall"
                icono: "󰒃"
                AjusteNota { text: fw.datos.hay ? "Cada cambio pide tu contraseña. Lo que permites aquí entra solo desde tu red local." : "Falta instalar el firewall: sudo pacman -S ufw"; }
                AjusteInterruptor {
                    property bool disponible: fw.datos.hay
                    etiqueta: "Firewall"
                    detalle: "Nadie entra a la laptop, salvo lo que permitas"
                    palabras: "cortafuegos ufw seguridad security"
                    activo: fw.datos.prendido
                    habilitado: !fw.ocupado
                    onCambiado: v => fw.cambiar(v ? "prender" : "apagar")
                }
                Repeater {
                    model: fw.conocidos
                    AjusteInterruptor {
                        required property var modelData
                        property bool disponible: fw.datos.hay
                        etiqueta: modelData.texto
                        detalle: modelData.detalle
                        palabras: "firewall permitir puerto port allow " + modelData.palabras
                        predeterminado: false
                        activo: modelData.puertos.every(p => fw.abiertos.includes(p))
                        habilitado: !fw.ocupado && fw.datos.prendido
                        onCambiado: v => fw.cambiar(v ? "permitir" : "quitar", ...modelData.puertos)
                    }
                }
                Repeater {
                    model: ScriptModel { values: fw.otros; objectProp: "id" }
                    AjusteBoton {
                        required property var modelData
                        etiqueta: (/^[\d:,]+$/.test(modelData.puerto) ? "Puerto " + modelData.puerto.replace(":", " a ") : "Regla " + modelData.puerto) + " · " + modelData.protos.join(" y ")
                        detalle: !modelData.propia ? "Hecha con ufw: se quita desde la terminal" : modelData.todos ? "Desde cualquier lugar" : "Desde tu red local"
                        palabras: "firewall puerto port"
                        texto: modelData.propia ? "Quitar" : ""
                        habilitado: !fw.ocupado
                        confirmar: true
                        onPulsado: fw.cambiar("quitar", ...modelData.puertos)
                    }
                }
                AjusteTexto {
                    property bool disponible: fw.datos.hay && fw.datos.prendido
                    etiqueta: "Permitir otro puerto"
                    palabras: "firewall abrir port open juego servidor"
                    pista: "8080, 5000/udp o 6000-6010"
                    valor: ""
                    valido: t => /^\d{1,5}([:-]\d{1,5})?(\/(tcp|udp))?$/.test(t) && t.match(/\d+/g).every(n => n > 0 && n <= 65535)
                    onCambiado: v => { const [p, proto] = v.replace("-", ":").split("/"); fw.cambiar("permitir", ...(proto ? [p + "/" + proto] : [p + "/tcp", p + "/udp"])); }
                }
                AjusteNota { text: fw.error; visible: text !== ""; alerta: true }
            }
        }
    }
}
