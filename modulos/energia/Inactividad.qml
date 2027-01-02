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

    // ---- bateria baja: un aviso cada vez que baja de lo elegido, y al 5 % se suspende antes de que se apague sola
    readonly property var total: UPower.displayDevice
    readonly property real umbral: Number(Preferencias.leer("energia.avisoBateria", 20)) || 0
    readonly property bool suspendeBaja: Preferencias.leer("energia.suspenderBaja", true) !== false
    readonly property bool gastando: enPila && total.ready
    readonly property bool baja: gastando && umbral > 0 && total.percentage * 100 <= umbral
    readonly property bool acaba: gastando && conBloqueo && suspendeBaja && total.percentage * 100 <= 5
    // Lo ya avisado sobrevive a recargar la UI.
    PersistentProperties { id: dicho; reloadableId: "energia-bateria"; property bool baja: false; property bool acaba: false }
    function alcanza(s) { const m = Math.round(s / 60), h = Math.floor(m / 60); return s <= 0 ? "Conecta el cargador." : "Alcanza para unos " + (h > 0 ? h + " h " + m % 60 + " min." : m + " minutos."); }
    onBajaChanged: {
        if (baja && !dicho.baja && !acaba) { avisa.cuerpo = alcanza(total.timeToEmpty); avisa.carga = Math.round(total.percentage * 100); avisa.running = true; }
        else if (!baja) avisa.signal(2);        // notify-send quita su aviso
        dicho.baja = baja;
    }
    onAcabaChanged: {
        if (acaba && !dicho.acaba) {
            avisa.signal(2);
            ultimo.running = true;
            cuenta.restart();
            Paneles.corto("󰂃", "Queda 5 % de batería: se suspende en 60 s");      // en «No molestar» el otro no sale
        } else if (!acaba) { cuenta.stop(); ultimo.signal(2); }
        dicho.acaba = acaba;
    }
    Process {
        id: avisa
        property int carga: 0
        property string cuerpo: ""
        command: ["setpriv", "--pdeathsig", "INT", "notify-send", "-a", "Energía", "-u", "critical", ...(PowerProfiles.profile === PowerProfile.PowerSaver ? [] : ["-A", "ahorra=Ahorrar energía"]), "-A", "no=Cerrar", "Queda " + carga + " % de batería", cuerpo]
        stdout: StdioCollector { id: eligio }
        onExited: if (eligio.text.trim() === "ahorra") PowerProfiles.profile = PowerProfile.PowerSaver
    }
    Process {
        id: ultimo
        command: ["setpriv", "--pdeathsig", "INT", "notify-send", "-a", "Energía", "-u", "critical", "-A", "ya=Suspender ya", "-A", "no=Cancelar", "Queda 5 %: se suspende en 60 s", "Conecta el cargador o cancela."]
        stdout: StdioCollector { id: decidio }
        // Cerrar el aviso es cancelar. Si no se pudo mostrar, la cuenta sigue: perder lo abierto es peor.
        onExited: codigo => { if (codigo !== 0) return; if (decidio.text.trim() === "ya" && cuenta.running) raiz.hacer("suspender"); cuenta.stop(); }
    }
    Timer { id: cuenta; interval: raiz.minuto * 1000; onTriggered: { raiz.hacer("suspender"); ultimo.signal(2); } }

    // Al recargar la UI la bateria tarda en contestar: eso no es conectar el cargador.
    Timer { id: asentado; property bool ya: false; interval: 3000; running: true; onTriggered: ya = true }
    onEnPilaChanged: if (asentado.ya && conPila && Preferencias.leer("notificaciones.cortos", true) !== false) Paneles.corto(enPila ? "󰂌" : "󰂄", (enPila ? "Con batería · " : "Cargador conectado · ") + Math.round(total.percentage * 100) + " %")

    Mando {
        target: "energia"
        function noDormir(): void { raiz.noDormir = !raiz.noDormir; }
    }
}
