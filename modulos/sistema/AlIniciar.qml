import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Lo que arranca al iniciar sesion (XDG autostart; con niri lo lanza systemd). Apagar no borra nada.
Scope {
    id: yo

    readonly property string programa: Quickshell.shellPath("modulos/sistema/apps.py")
    property var entradas: []       // [{ id, nombre, activa, propia, sistema }]
    property var apps: []           // las que se pueden agregar
    property bool lanza: true       // la sesion usa xdg-desktop-autostart.target
    property string error: ""

    Component.onCompleted: Secciones.registrar("inicio", 40, bloque, "sistema", "Al iniciar sesión", "󰐥")
    Component.onDestruction: Secciones.quitar("inicio")

    function leer() { lector.running = true; }
    function hacer(que) {
        if (orden.running) return;
        error = "";
        orden.command = ["python3", programa].concat(que);
        orden.running = true;
    }
    Process {
        id: lector
        command: ["python3", yo.programa, "inicio"]
        stdout: StdioCollector {
            onStreamFinished: { try { const d = JSON.parse(text); yo.entradas = d.entradas; yo.apps = d.apps; } catch (e) {} }
        }
    }
    Process {
        id: orden
        stderr: StdioCollector { id: err }
        onExited: codigo => {
            if (codigo !== 0) yo.error = "No se cambió: " + (err.text.trim().split("\n").pop() || "no se pudo");
            yo.leer();
        }
    }
    Process {
        id: sesion
        command: ["systemctl", "--user", "is-active", "--quiet", "xdg-desktop-autostart.target"]
        onExited: codigo => yo.lanza = codigo === 0
    }

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { yo.error = ""; yo.leer(); sesion.running = true; }
            Apartado {
                titulo: "Al iniciar sesión"
                icono: "󰐥"
                AjusteNota {
                    text: yo.lanza ? "Estos programas arrancan solos. Los cambios se notan la próxima vez que entres."
                                   : "Ojo: esta sesión no lanza estos programas (falta xdg-desktop-autostart.target)."
                    tono: yo.lanza ? Tema.textoSuave : Tema.naranja
                }
                AjusteNota { text: yo.error; visible: text !== ""; tono: Tema.naranja }
                Repeater {
                    model: yo.entradas
                    AjusteInterruptor {
                        required property var modelData
                        etiqueta: modelData.nombre
                        detalle: modelData.propia ? "La agregaste tú" : modelData.sistema ? "Viene con el sistema" : "La puso un programa"
                        palabras: "autostart startup inicio arranque"
                        activo: modelData.activa
                        onCambiado: v => yo.hacer(["prender", modelData.id, v ? "1" : "0"])
                    }
                }
                Selector {
                    property bool disponible: yo.apps.length > 0
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Agregar una aplicación"
                    palabras: "autostart startup inicio arranque add"
                    opciones: yo.apps
                    valor: ""
                    onElegido: v => yo.hacer(["agregar", v])
                }
                Repeater {
                    model: yo.entradas.filter(e => e.propia)
                    AjusteBoton {
                        required property var modelData
                        etiqueta: "Quitar " + modelData.nombre
                        palabras: "autostart startup remove borrar"
                        texto: "Quitar"
                        confirmar: true
                        tono: Tema.rosa
                        onPulsado: yo.hacer(["quitar", modelData.id])
                    }
                }
            }
        }
    }
}
