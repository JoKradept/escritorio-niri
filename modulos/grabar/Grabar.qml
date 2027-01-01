import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo

// Modulo "grabar": captura (con edicion) y video de una pantalla, una ventana o una seccion.
// El atajo abre la pantalla de Captura; mientras se graba, el de video detiene y guarda. Lo hace grabar.sh.
//   qs -c escritorio ipc call grabar alternar|foto|empezar <que>|detener|pausa|ultimos|tomar <que>|editar <imagen>|recortar <video>
Scope {
    id: modulo

    readonly property string programa: Quickshell.shellPath("modulos/grabar/grabar.sh")
    property var estado: null               // { que, geometria, archivo, desde, pausado, perdido } mientras se graba
    onEstadoChanged: Paneles.grabando = estado
    readonly property bool pausable: captura.prendida("pausa")

    Captura { id: captura; grabando: modulo.estado !== null; onGrabar: que => { modulo.que = que; arranque.restart(); } }
    AjustesGrabar { cap: captura }
    property string que: ""                 // "pantalla:<puerto>" | "ventana" | "seccion:WxH+X+Y"

    IpcHandler {
        target: "grabar"
        function alternar(): void { if (modulo.estado) modulo.detener(); else if (captura.abierta) captura.cerrar(); else captura.abrir(true); }
        function foto(): void { if (captura.abierta || captura.faltan > 0) captura.cerrar(); else captura.abrir(false); }
        function empezar(que: string): void { modulo.que = que; arranque.restart(); }     // con los ajustes de la ultima vez
        function detener(): void { modulo.detener(); }
        function pausa(): void { modulo.pausar(); }
        function ultimos(): void { captura.guardarUltimos(); }
        // Foto directa: "pantalla:<puerto>" o "ventana". Con "seccion" se abre la captura.
        function tomar(que: string): void { toma.que = que; toma.restart(); }
        function editar(imagen: string): void { captura.editar(imagen); }
        function recortar(video: string): void { corte.video = video; }
    }
    function detener() { Quickshell.execDetached([programa, "detener"]); mirar.restart(); }
    function pausar() { if (estado && pausable) { Quickshell.execDetached([programa, "pausa"]); consultaLuego.restart(); } }
    Timer { id: consultaLuego; interval: 150; onTriggered: consulta.running = true }
    // Se espera a que ya no se vea lo que lo pidio: si no, sale en la foto o al principio del video.
    Timer {
        id: toma
        property string que: ""
        interval: 350
        onTriggered: if (que === "seccion") captura.abrir(false); else { Sonidos.toca("shutter"); Quickshell.execDetached([modulo.programa, "foto", que]); }
    }
    Timer {
        id: arranque
        interval: 350
        onTriggered: {
            if (modulo.estado) return;      // ya se esta grabando
            const camara = captura.prendida("camara") && captura.ajustes.conCamara ? "camara:" + captura.ajustes.camara : "";
            Quickshell.execDetached([modulo.programa, "empezar", modulo.que, captura.audio, [captura.opciones, camara].filter(o => o).join(",")]);
            modulo.pendiente = 60;
        }
    }
    LazyLoader {
        id: corte
        property string video: ""
        active: video !== ""
        RecorteVideo { video: corte.video; programa: modulo.programa; onCerrar: corte.video = "" }
    }

    // ---- se esta grabando? Se pregunta solo al arrancar la UI, al empezar y mientras se graba.
    property int pendiente: 1               // cuantas veces mas preguntar aunque no haya nada
    Timer {
        id: mirar
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: modulo.estado !== null || modulo.pendiente > 0
        onTriggered: { if (modulo.pendiente > 0) modulo.pendiente--; if (!consulta.running) consulta.running = true; }
    }
    Process {
        id: consulta
        command: [modulo.programa, "estado"]
        stdout: StdioCollector {
            onStreamFinished: {
                let e = null;
                try { e = JSON.parse(text); } catch (x) {}
                if (e) modulo.pendiente = 0;
                modulo.estado = e;
                modulo.ahora = Date.now();
            }
        }
    }
    property real ahora: Date.now()

    // ---- el tiempo, en una pantalla que no se este grabando (con una sola no sale: quedaria en el video)
    readonly property var libre: {
        if (!estado || !(estado.desde > 0)) return null;
        const l = Array.from(Quickshell.screens);
        if (estado.que === "ventana") return l[0] ?? null;      // el portal da solo la ventana; ademas es "-privado"
        const g = /^(\d+)x(\d+)\+(-?\d+)\+(-?\d+)$/.exec(estado.geometria);
        if (g) {
            const [w, h, x, y] = g.slice(1).map(Number);
            return l.find(p => x + w <= p.x || x >= p.x + p.width || y + h <= p.y || y >= p.y + p.height) ?? null;
        }
        return l.find(p => "pantalla:" + p.name !== estado.que) ?? null;
    }
    LazyLoader {
        active: modulo.libre !== null
        PanelWindow {
            screen: modulo.libre
            anchors { bottom: true; right: true }
            margins { bottom: 18; right: 18 }
            implicitWidth: pieza.width + 16
            implicitHeight: 40
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-grabar-privado"
            Forma {
                id: pieza
                anchors.centerIn: parent
                width: fila.implicitWidth + 32
                height: 34
                color: zona.containsMouse ? Qt.lighter(Tema.rojo, 1.1) : Tema.rojo
            }
            Row {
                id: fila
                anchors.centerIn: parent
                readonly property bool quieta: (modulo.estado?.pausado ?? 0) > 0
                spacing: 8
                Icono {
                    visible: modulo.pausable
                    text: fila.quieta ? "󰐊" : "󰏤"
                    tono: Tema.sobre(Tema.rojo)
                    opacity: pausa.containsMouse ? 0.6 : 1
                    MouseArea { id: pausa; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modulo.pausar() }
                    Globo { arriba: true; visible: pausa.containsMouse; texto: fila.quieta ? "Seguir grabando" : "Pausar" }
                }
                Item {
                    width: dice.implicitWidth; height: 34 - 2 * 8
                    Row {
                        id: dice
                        spacing: 8
                        anchors.verticalCenter: parent.verticalCenter
                        Icono { text: zona.containsMouse ? "󰓛" : "󰑊"; tono: Tema.sobre(Tema.rojo) }
                        Texto {
                            readonly property int s: Math.max(0, Math.floor((modulo.estado?.pausado || modulo.ahora / 1000) - (modulo.estado?.desde ?? 0) - (modulo.estado?.perdido ?? 0)))
                            readonly property string reloj: Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
                            text: zona.containsMouse ? "Detener" : fila.quieta ? "En pausa" : reloj
                            tipo: "control"
                            font.weight: Font.Black
                            tono: Tema.sobre(Tema.rojo)
                        }
                    }
                    MouseArea { id: zona; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: modulo.detener() }
                }
            }
        }
    }
}
