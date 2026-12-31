import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import qs.nucleo

// Emparejar por Bluetooth: corre agente-bluetooth.py (el agente de BlueZ) y muestra lo que pregunta:
// comparar el codigo, escribir un PIN o ver el que hay que teclear en el aparato.
Scope {
    id: emparejar

    property var pantalla: null
    property var pregunta: null             // { id, tipo, nombre, codigo }
    property bool saliendo: false

    function llega(linea) {
        let d;
        try { d = JSON.parse(linea); } catch (e) { return; }
        if (d.quitar !== undefined) { if (pregunta?.id === d.quitar) irse(); return; }
        despedida.stop();
        saliendo = false;
        pregunta = d;
    }
    function irse() { if (pregunta) { saliendo = true; despedida.restart(); } }
    function responder(ok, texto) {
        if (saliendo || !pregunta) return;
        agente.write(JSON.stringify({ id: pregunta.id, ok: ok, texto: texto }) + "\n");
        irse();
    }
    Timer { id: despedida; interval: 220; onTriggered: { emparejar.pregunta = null; emparejar.saliendo = false; } }

    // Con el Bluetooth apagado nadie se empareja: el agente (16 MB) no corre.
    readonly property bool hace: Bluetooth.defaultAdapter?.enabled ?? false
    Process {
        id: agente
        command: ["python3", Quickshell.shellPath("modulos/barra/agente-bluetooth.py")]
        running: emparejar.hace
        stdinEnabled: true
        stdout: SplitParser { onRead: linea => emparejar.llega(linea) }
        stderr: SplitParser { onRead: linea => console.warn("agente-bluetooth: " + linea) }
        onExited: { emparejar.irse(); otraVez.start(); }
    }
    Timer { id: otraVez; interval: 5000; onTriggered: agente.running = Qt.binding(() => emparejar.hace) }

    LazyLoader {
        active: emparejar.pregunta !== null && emparejar.pantalla !== null
        Dialogo {
            id: dialogo
            readonly property var d: emparejar.pregunta ?? ({})
            readonly property bool escribe: d.tipo === "pin" || d.tipo === "clave"

            pantalla: emparejar.pantalla
            saliendo: emparejar.saliendo
            icono: "󰂯"
            tono: Tema.azul
            titulo: d.tipo === "conectar" ? "Conexión Bluetooth" : "Emparejar por Bluetooth"
            texto: {
                const n = "«" + (d.nombre ?? "").replace(/</g, "‹") + "»";     // lo elige el otro: que no pase por HTML
                switch (d.tipo) {
                case "codigo": return "¿" + n + " muestra este mismo código?";
                case "permitir": return n + " quiere emparejarse con este equipo.";
                case "conectar": return n + " quiere conectarse a este equipo.";
                case "mostrar": return "Escribe este código en " + n + " y presiona Enter ahí.";
                default: return "Escribe el código de " + n + ". Si no muestra ninguno, prueba 0000 o 1234.";
                }
            }
            si: d.tipo === "mostrar" ? "Ocultar" : d.tipo === "conectar" ? "Permitir" : "Emparejar"
            listo: d.tipo === "pin" ? campo.texto !== "" : d.tipo === "clave" ? /^[0-9]{1,6}$/.test(campo.texto) : true
            onAceptar: emparejar.responder(true, campo.texto)
            onCancelar: emparejar.responder(false, "")
            onDChanged: preparar()
            Component.onCompleted: preparar()
            function preparar() { if (emparejar.pregunta) { campo.limpiar(); if (escribe) campo.enfocar(); } }

            Texto {
                visible: text !== ""
                Layout.fillWidth: true
                text: dialogo.d.codigo ?? ""
                tipo: "titulo"
                font.pixelSize: 40
                font.letterSpacing: 6
                horizontalAlignment: Text.AlignHCenter
            }
            CampoClave {
                id: campo
                visible: dialogo.escribe
                secreto: false
                pista: "Código"
                onAceptado: if (dialogo.listo) dialogo.aceptar()
            }
        }
    }
}
