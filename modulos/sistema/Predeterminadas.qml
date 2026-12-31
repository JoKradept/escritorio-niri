import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Con que se abre cada cosa (xdg-mime). No hay valor de fabrica: manda lo que ya tenia el sistema.
Scope {
    id: yo

    readonly property string programa: Quickshell.shellPath("modulos/sistema/apps.py")
    property var filas: []          // [{ clave, etiqueta, actual, opciones }]
    property string error: ""
    readonly property var sinonimos: ({
        navegador: "browser web internet", correo: "mail email", archivos: "files explorador carpetas file manager",
        editor: "text editor notas", imagenes: "fotos image viewer visor", video: "videos player reproductor",
        musica: "music audio reproductor", pdf: "documentos document viewer", comprimidos: "zip archive tar rar", terminal: "consola console"
    })

    Component.onCompleted: Secciones.registrar("predeterminadas", 30, bloque, "sistema", "Predeterminadas", "󰀻")
    Component.onDestruction: Secciones.quitar("predeterminadas")

    function leer() { lector.running = true; }
    function poner(clave, id) {
        if (orden.running) return;
        error = "";
        orden.command = ["python3", programa, "poner", clave, id];
        orden.running = true;
    }
    Process {
        id: lector
        command: ["python3", yo.programa, "predeterminadas"]
        stdout: StdioCollector { onStreamFinished: { try { yo.filas = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: orden
        stderr: StdioCollector { id: err }
        onExited: codigo => {
            if (codigo !== 0) yo.error = "No se cambió: " + (err.text.trim().split("\n").pop() || "no se pudo");
            yo.leer();
        }
    }

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { yo.error = ""; yo.leer(); }
            Apartado {
                titulo: "Predeterminadas"
                icono: "󰀻"
                AjusteNota { text: yo.error; visible: text !== ""; tono: Tema.naranja }
                Repeater {
                    model: yo.filas
                    Selector {
                        required property var modelData
                        property bool disponible: modelData.opciones.length > 0
                        Layout.fillWidth: true
                        Layout.bottomMargin: empuje
                        listaRecta: true
                        etiqueta: modelData.etiqueta
                        palabras: "default apps predeterminada abrir " + (yo.sinonimos[modelData.clave] ?? "")
                        opciones: modelData.opciones
                        valor: modelData.actual
                        onElegido: v => yo.poner(modelData.clave, v)
                    }
                }
            }
        }
    }
}
