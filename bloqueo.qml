//@ pragma UseQApplication
// DefaultEnv: si nucleo/reiniciar.sh ya puso otra escala (ajustes > Tamaño), gana esa.
//@ pragma DefaultEnv QT_SCALE_FACTOR = 1.2
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.modulos.bloqueo
import qs.nucleo

// La pantalla de bloqueo. Proceso aparte de la UI; lo arranca modulos/bloqueo/bloquear.sh.
// Tapa y bloquea niri (ext-session-lock): si este proceso muere, niri sigue bloqueado y systemd lo repone.
ShellRoot {
    id: bloqueo

    property string clave: ""
    property bool ocupado: false
    property bool yendose: false
    // Lo que comparten las pantallas: se ve igual en todas, aunque el teclado este en una.
    property bool abierto: false
    property string escrito: ""
    property string queja: ""
    property var avisos: []             // [{ app, cuantas, cuando }]
    signal fallo

    // Editar la UI con la pantalla bloqueada no debe recargar esto.
    Component.onCompleted: Quickshell.watchFiles = false

    function entrar(c) {
        if (ocupado || yendose || c === "") return;
        ocupado = true;
        queja = "";
        clave = c;
        if (!pam.start()) fallar("No se pudo revisar la contraseña.");
    }
    function fallar(motivo) { ocupado = false; clave = ""; queja = motivo; fallo(); }

    PamContext {
        id: pam
        config: "login"
        property string dicho: ""
        onActiveChanged: if (active) dicho = ""
        onPamMessage: {
            if (responseRequired) { respond(bloqueo.clave); bloqueo.clave = ""; }
            else if (message !== "") dicho = message;
        }
        onCompleted: r => {
            if (r === PamResult.Success) { bloqueo.ocupado = false; bloqueo.yendose = true; salida.start(); }
            else bloqueo.fallar(/locked/i.test(dicho) ? "Demasiados intentos: espera unos minutos y vuelve a probar."
                           : r === PamResult.Failed || r === PamResult.MaxTries ? "Contraseña incorrecta." : "No se pudo revisar la contraseña.");
        }
    }
    // Se desvanece, desbloquea, y sale hasta que niri ya lo supo: salir antes lo dejaria bloqueado.
    Timer { id: salida; interval: 620; onTriggered: { candado.locked = false; adios.start(); } }
    Timer { id: adios; interval: 400; onTriggered: Qt.quit() }

    // Los avisos los manda la barra (modulos/barra/Avisos.qml), un renglon JSON en cada cambio.
    Socket {
        id: canal
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-avisos.sock"
        connected: true
        parser: SplitParser { onRead: l => { try { bloqueo.avisos = JSON.parse(l); } catch (e) {} } }
    }
    Timer { running: !canal.connected; repeat: true; interval: 3000; onTriggered: canal.connected = true }

    WlSessionLock {
        id: candado
        locked: true
        onSecureChanged: if (secure) Quickshell.execDetached(["systemd-notify", "--ready"])
        WlSessionLockSurface {
            id: superficie
            color: Tema.gris("#1d171b")
            Escena {
                anchors.fill: parent
                raiz: bloqueo
                pantalla: superficie.screen?.name ?? ""
            }
        }
    }
}
