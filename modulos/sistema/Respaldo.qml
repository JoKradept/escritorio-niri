import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Llevar los ajustes a otro equipo (o compartirlos) y volver a los de fabrica. Ver respaldo.py.
Scope {
    id: yo

    property var pendiente: null    // { ruta, cuantos, ignorado }: elegido, falta confirmar
    property string aviso: ""

    Component.onCompleted: Secciones.registrar("respaldo", 20, bloque, "ayuda", "Respaldo", "󰁯")
    Component.onDestruction: Secciones.quitar("respaldo")

    function hacer(accion, ruta) {
        if (orden.running || recarga.running) return;
        aviso = "";
        orden.accion = accion;
        orden.command = ["python3", Quickshell.shellPath("modulos/sistema/respaldo.py"), accion,
                         Quickshell.statePath(""), Quickshell.shellPath("")].concat(ruta ? [ruta] : []);
        // La ventana de archivos quedaria detras de los ajustes: se cierran y se vuelven a abrir.
        if (accion === "exportar" || accion === "revisar") Paneles.activo = "";
        orden.running = true;
    }
    Process {
        id: orden
        property string accion: ""
        stdout: StdioCollector { id: salida }
        stderr: StdioCollector { id: err }
        onExited: codigo => {
            let r = {};
            try { r = JSON.parse(salida.text); } catch (e) {}
            if (codigo !== 0) yo.aviso = "No se pudo: " + (err.text.trim().split("\n").pop() || "error");
            else if (accion === "exportar" && r.ruta)
                yo.aviso = "Guardado en " + r.ruta + (r.omitidos.length ? ". Dejé fuera por ser personales: " + r.omitidos.join(", ") : "");
            else if (accion === "revisar") yo.pendiente = r.ruta ? r : null;
            else if (r.ajustes) {
                yo.pendiente = null;
                yo.aviso = "Listo. Lo de antes quedó en " + r.copia + ". La interfaz se recarga en un momento.";
                // Los valores de las otras apps no viven aqui, solo los de antes de cambiarlos (ver Aspecto).
                const antes = Preferencias.leer("aspecto.antes", {});
                if (accion === "restablecer") for (const k in antes) Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", k, "" + antes[k]]);
                Preferencias.reemplazar(accion === "importar" && Object.keys(antes).length ? Object.assign({}, r.ajustes, { "aspecto.antes": antes }) : r.ajustes);
                recarga.start();
            }
            if (accion === "exportar" || accion === "revisar") Secciones.abrir("respaldo");
        }
    }
    // Barra, avisos y captura leen sus archivos al arrancar. La espera deja que los modulos escriban lo de niri.
    Timer { id: recarga; interval: 1500; onTriggered: Quickshell.reload(false) }

    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Respaldo"
                icono: "󰁯"
                AjusteNota { text: "El archivo lleva solo ajustes: sin contraseñas, redes, historial ni rutas tuyas." }
                AjusteNota { text: yo.aviso; visible: text !== ""; tono: Tema.acento }
                AjusteBoton {
                    etiqueta: "Guardar mis ajustes en un archivo"
                    palabras: "export exportar backup copia compartir share"
                    texto: "Exportar"
                    onPulsado: yo.hacer("exportar")
                }
                AjusteBoton {
                    etiqueta: "Usar los ajustes de un archivo"
                    palabras: "import importar restore restaurar backup"
                    texto: "Elegir"
                    onPulsado: yo.hacer("revisar")
                }
                AjusteBoton {
                    property bool disponible: yo.pendiente !== null
                    etiqueta: "¿Importar " + (yo.pendiente?.cuantos ?? 0) + " ajustes?"
                    detalle: !yo.pendiente ? "" : yo.pendiente.ruta.split("/").pop() + ". Usa solo archivos de gente de confianza."
                        + (yo.pendiente.ignorado.length ? " No reconozco y no uso: " + yo.pendiente.ignorado.join(", ") : "")
                    palabras: "import importar"
                    texto: "Importar"
                    tono: Tema.naranja
                    onPulsado: yo.hacer("importar", yo.pendiente.ruta)
                }
                AjusteBoton {
                    etiqueta: "Restablecer todo"
                    detalle: "Vuelve a como venía. Antes guarda una copia."
                    palabras: "reset default fabrica borrar factory"
                    texto: "Restablecer"
                    confirmar: true
                    tono: Tema.rosa
                    onPulsado: yo.hacer("restablecer")
                }
            }
        }
    }
}
