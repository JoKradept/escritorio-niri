import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo

// Captura larga: se desplaza la pagina a mano y lo que va apareciendo en la seccion se une en una sola
// imagen (larga.py). El marco y los botones van afuera de la seccion para no salir en ella.
PanelWindow {
    id: larga
    property var mon: ({ x: 0, y: 0, w: 1, h: 1 })
    property rect zona                      // en pixeles logicos de niri, dentro de esta pantalla
    readonly property real k: width / Math.max(1, mon.w)
    readonly property string base: Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-larga-" + Quickshell.processId
    property int alto: 0
    property bool perdida: false            // el ultimo cuadro no se pudo unir
    property bool ocupada: false
    property bool terminando: false
    property int turno: 0
    signal lista(string ruta, string mide)
    signal cancelada

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-captura-privado"
    mask: Region { item: barra }            // lo demas pasa a la app, para poder desplazarla

    Item {
        opacity: 0.004                      // casi invisible, pero no cero: asi se siguen pidiendo cuadros
        Item {
            id: marco
            clip: true
            width: pide.w / pide.real * larga.k; height: pide.h / pide.real * larga.k
            ScreencopyView {
                id: vista
                captureSource: larga.screen
                live: true
                paintCursor: false
                x: -(larga.zona.x - larga.mon.x) * larga.k; y: -(larga.zona.y - larga.mon.y) * larga.k
                width: larga.width; height: larga.height
            }
        }
    }
    // Lo que se pide debe dar enteros al multiplicarlo por la escala de Qt (ver Lienzo.tomar): se quitan unos pixeles.
    QtObject {
        id: pide
        readonly property real real: vista.sourceSize.width > 0 ? vista.sourceSize.width / larga.mon.w : 1
        readonly property int w: justo(Math.round(larga.zona.width * real))
        readonly property int h: justo(Math.round(larga.zona.height * real))
        function justo(n) { let i = n; while (i > 1 && i > n - 100 && Math.abs(i / larga.devicePixelRatio - Math.round(i / larga.devicePixelRatio)) > 0.0001) i--; return i; }
    }
    function tomar() {
        if (ocupada || !vista.hasContent || !une.running) return;
        ocupada = true;
        const ruta = base + "-" + (++turno) + ".ppm", d = devicePixelRatio;
        const bien = marco.grabToImage(r => { if (r.saveToFile(ruta)) une.write(ruta + "\n"); else ocupada = false; }, Qt.size(Math.round(pide.w / d), Math.round(pide.h / d)));
        if (!bien) ocupada = false;
    }
    Timer { interval: 90; repeat: true; running: !larga.terminando; onTriggered: larga.tomar() }
    Process {
        id: une
        running: true
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("modulos/grabar/larga.py"), larga.base + ".ppm"]
        stdout: SplitParser {
            onRead: l => {
                const [a, si] = l.split(" ");
                larga.alto = parseInt(a); larga.perdida = si !== "si"; larga.ocupada = false;
                if (larga.terminando) une.stdinEnabled = false;
            }
        }
        onExited: codigo => {
            if (larga.terminando && codigo === 0) larga.lista(larga.base + ".ppm", pide.w + "x" + larga.alto);
            else larga.cancelada();
        }
    }
    // El cuadro que venga en camino todavia cuenta.
    function terminar() { terminando = true; if (!ocupada) une.stdinEnabled = false; }
    Component.onDestruction: if (!terminando) Quickshell.execDetached(["sh", "-c", 'sleep 1; rm -f "$1"-*.ppm "$1.ppm"', "sh", base]);

    Rectangle {
        x: (larga.zona.x - larga.mon.x) * larga.k - 4; y: (larga.zona.y - larga.mon.y) * larga.k - 4
        width: larga.zona.width * larga.k + 8; height: larga.zona.height * larga.k + 8
        color: "transparent"
        border.width: 2
        border.color: larga.perdida ? Tema.amarillo : Tema.acento
    }
    Rectangle {
        id: barra
        readonly property real abajo: (larga.zona.y - larga.mon.y + larga.zona.height) * larga.k + 10
        readonly property real arriba: (larga.zona.y - larga.mon.y) * larga.k - height - 10
        x: Math.max(6, Math.min(larga.width - width - 6, (larga.zona.x - larga.mon.x + larga.zona.width / 2) * larga.k - width / 2))
        y: abajo + height <= larga.height ? abajo : arriba
        width: fila.implicitWidth + 10; height: 44; radius: 9
        color: Tema.fondoMedio
        border.width: 1
        border.color: Tema.superficie
        Row {
            id: fila
            x: 5; y: 5
            spacing: 4
            Letra {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 10; rightPadding: 8
                text: larga.perdida ? "Muy rápido: regresa un poco" : larga.alto > pide.h ? "Llevas " + larga.alto + " px" : "Baja despacio por la página"
                osu: 16; peso: Font.Bold
                tono: larga.perdida ? Tema.amarillo : Tema.texto
            }
            BotonCaptura { conTexto: true; principal: true; icono: "󰄬"; texto: "Listo"; onPulsado: larga.terminar() }
            BotonCaptura { conTexto: true; icono: "󰅖"; texto: "Cancelar"; onPulsado: larga.cancelada() }
        }
    }
}
