//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import qs.nucleo

// Pantalla de inicio de sesion. NO es parte de la UI normal: greetd la abre antes de entrar, con el
// usuario "greeter" y desde una copia en /usr/share/escritorio-entrada (ver sistema/instalar.sh).
ShellRoot {
    id: raiz

    property var usuarios: []
    property int cual: 0
    readonly property string usuario: usuarios[cual] ?? ""
    property string clave: ""
    property string aviso: ""
    property bool ocupado: false
    property bool yendose: false
    property string pantalla: ""
    // Lo que comparten las pantallas: el formulario sale en todas y se ve igual en todas.
    property bool abierto: false
    property string escrito: ""
    signal fallo(string motivo)

    FileView {
        path: "/etc/passwd"
        onLoaded: raiz.usuarios = text().split("\n").map(l => l.split(":")).filter(c => +c[2] >= 1000 && +c[2] < 60000 && !/(nologin|false)$/.test(c[6])).map(c => c[0])
    }
    // El teclado va fijo a la pantalla con el foco al arrancar; las demas solo reflejan lo que se escribe.
    Process {
        running: true
        command: ["niri", "msg", "--json", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { raiz.pantalla = JSON.parse(text).name; } catch (e) {}
                if (!Array.from(Quickshell.screens).some(p => p.name === raiz.pantalla)) raiz.pantalla = Quickshell.screens[0]?.name ?? "";
            }
        }
    }

    function entrar(c) { ocupado = true; aviso = ""; clave = c; Greetd.createSession(usuario); }
    function fallar(motivo) { ocupado = false; clave = ""; fallo(motivo); }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) { Greetd.respond(raiz.clave); raiz.clave = ""; }
            else if (error) raiz.aviso = message;
        }
        function onAuthFailure(message) { raiz.fallar(raiz.aviso || "Contraseña incorrecta. Inténtalo de nuevo."); }
        function onError(error) { raiz.fallar("No se pudo iniciar: " + error); }
        function onReadyToLaunch() { raiz.yendose = true; salida.start(); }
    }
    // Deja que se desvanezca y entra. niri-session es lo mismo que se escribia en la consola.
    Timer { id: salida; interval: 300; onTriggered: Greetd.launch(["niri-session"]) }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: ventana
            required property var modelData
            readonly property bool principal: modelData.name === raiz.pantalla
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Tema.gris("#1d171b")
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "escritorio-entrada"
            WlrLayershell.keyboardFocus: principal ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            FondoTriangulos { anchors.fill: parent; nombre: ventana.modelData.name }
            Loader {
                id: carga
                anchors.fill: parent
                focus: true
                sourceComponent: Acceso {
                    id: acceso
                    usuario: raiz.usuario
                    ocupado: raiz.ocupado
                    yendose: raiz.yendose
                    onEnviar: c => raiz.entrar(c)
                    onOrden: o => Quickshell.execDetached(["systemctl", o])
                    onOtroUsuario: if (!raiz.ocupado) raiz.cual = (raiz.cual + 1) % Math.max(1, raiz.usuarios.length)
                    Connections { target: raiz; function onFallo(motivo) { acceso.fallo(motivo); } }
                    // Copia de ida y vuelta: al no cambiar el valor, la copia se detiene sola.
                    onAbiertoChanged: raiz.abierto = abierto
                    onEscritoChanged: raiz.escrito = escrito
                    Connections {
                        target: raiz
                        // abrir() tambien pone el cursor en la contrasena: sin eso, la pantalla con el
                        // teclado quedaba abierta pero sin campo activo y las teclas se perdian.
                        function onAbiertoChanged() {
                            if (raiz.abierto) acceso.abrir("");
                            else { acceso.abierto = false; acceso.forceActiveFocus(); }
                        }
                        function onEscritoChanged() { acceso.escrito = raiz.escrito; }
                    }
                }
            }
        }
    }
}
