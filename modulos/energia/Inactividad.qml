import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.nucleo

// Lo que pasa cuando nadie usa el equipo: oscurecer, apagar pantallas, bloquear y suspender, cada cosa a sus minutos.
// De fabrica todo esta en 0 (nunca) y no hay ningun monitor. Los videos lo detienen solos (inhibidor de Wayland).
Scope {
    id: raiz

    readonly property var acciones: [
        { v: "oscurecer", t: "Oscurecer la pantalla", p: "aviso atenuar dim brillo", maximo: 60, paso: 1 },
        { v: "pantallas", t: "Apagar las pantallas", p: "monitor dpms screen off", maximo: 60, paso: 1 },
        { v: "bloquear", t: "Bloquear", p: "lock contraseña", maximo: 60, paso: 1 },
        { v: "suspender", t: "Suspender", p: "dormir sleep suspend", maximo: 180, paso: 5 }
    ]
    readonly property bool conPila: UPower.devices.values.some(d => d.isLaptopBattery)
    readonly property bool enPila: conPila && UPower.onBattery
    readonly property bool conBloqueo: Secciones.lista.some(s => s.nombre === "bloqueo")   // bloquear y suspender son suyos
    readonly property int minuto: parseInt(Quickshell.env("ESCRITORIO_MINUTO")) || 60       // en segundos; las pruebas lo acortan

    // Se olvida al reiniciar: solo sobrevive a recargar la UI.
    PersistentProperties { id: temporal; reloadableId: "energia-no-dormir"; property bool noDormir: false }
    property alias noDormir: temporal.noDormir

    function clave(accion, pila) { return "inactividad." + (pila ? "bateria." : "") + accion; }
    function minutos(accion, pila) { const v = Number(Preferencias.leer(clave(accion, pila), 0)); return v > 0 ? Math.max(1, Math.min(v, 1440)) : 0; }

    function hacer(accion) {
        if (accion === "pantallas") Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"]);
        else Paneles.llamar("bloqueo", accion === "bloquear" ? "inactividad" : accion);     // su "suspender" bloquea primero: nunca se duerme abierto
    }

    Variants {
        id: vigias
        model: raiz.noDormir || Juego.despierto ? [] : raiz.acciones.map(a => a.v).filter(a => raiz.minutos(a, raiz.enPila) > 0 && (raiz.conBloqueo || (a !== "bloquear" && a !== "suspender")))
        Scope {
            id: vigia
            required property string modelData
            readonly property bool quieto: monitor.isIdle
            property bool pendiente: false
            IdleMonitor {
                id: monitor
                timeout: raiz.minutos(vigia.modelData, raiz.enPila) * raiz.minuto
                respectInhibitors: true
                onIsIdleChanged: {
                    if (isIdle && vigia.modelData === "bloquear") raiz.hacer("bloquear");
                    else vigia.pendiente = isIdle && vigia.modelData !== "oscurecer";
                }
            }
            // Si algo se cortaria (ver libre.sh), se vuelve a ver cada minuto mientras nadie toque nada.
            Timer {
                running: vigia.pendiente
                interval: raiz.minuto * 1000
                repeat: true
                triggeredOnStart: true
                onTriggered: {
                    const suena = vigia.modelData === "suspender" && Preferencias.leer("inactividad.musica", true) !== false && Mpris.players.values.some(p => p.isPlaying);
                    if (!suena) revisa.running = true;
                }
            }
            Process {
                id: revisa
                command: ["sh", Quickshell.shellPath("modulos/energia/libre.sh"), vigia.modelData]
                onExited: codigo => { if (codigo === 0 && vigia.pendiente) { vigia.pendiente = false; raiz.hacer(vigia.modelData); } }
            }
        }
    }

    // ---- el aviso: un velo negro que deja pasar todo y se quita al tocar algo
    readonly property bool oscuro: vigias.instances.some(v => v.modelData === "oscurecer" && v.quieto)
    property real velo: oscuro ? 0.7 : 0
    Behavior on velo { NumberAnimation { duration: raiz.oscuro ? 1500 : 200 } }
    readonly property bool conVelo: velo > 0
    Variants {
        model: raiz.conVelo ? Quickshell.screens : []
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Qt.rgba(0, 0, 0, raiz.velo)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-oscuro-privado"
            mask: Region {}
        }
    }

    // ---- bateria baja: un aviso cada vez que baja de lo elegido
    readonly property real umbral: Number(Preferencias.leer("energia.avisoBateria", 0)) || 0
    readonly property bool baja: enPila && umbral > 0 && UPower.displayDevice.ready && UPower.displayDevice.percentage * 100 <= umbral
    onBajaChanged: if (baja) Quickshell.execDetached(["notify-send", "-a", "Energía", "-u", "critical", "Batería baja", "Queda " + Math.round(UPower.displayDevice.percentage * 100) + " %. Conecta el cargador."])

    IpcHandler {
        target: "energia"
        function noDormir(): void { raiz.noDormir = !raiz.noDormir; }
    }
}
