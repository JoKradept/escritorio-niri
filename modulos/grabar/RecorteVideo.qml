import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo

// Quita lo que sobra al principio y al final de un video, y lo guarda aparte como video o GIF.
// Sin reproductor: ffmpeg saca una tira de cuadros y el que esta en la orilla que se mueve.
PanelWindow {
    id: corte
    property string video: ""
    property string programa: ""
    signal cerrar
    property real dura: 0
    property real inicio: 0
    property real fin: 0
    property real mirando: 0                // el segundo que se ve en grande
    onMirandoChanged: if (!cuadro.running) cuadro.running = true; else cuadro.otra = true
    readonly property string carpeta: Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-recorte"
    readonly property int cuadros: 12
    property int vuelta: 0
    property int hechos: 0
    function reloj(s) { return Math.floor(s / 60) + ":" + (s % 60).toFixed(1).padStart(4, "0"); }
    function guardar(tipo) { Quickshell.execDetached([programa, "cortar", video, inicio.toFixed(3), fin.toFixed(3), tipo]); cerrar(); }

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "#b0000000"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-captura-privado"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Process {
        running: true
        command: ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", corte.video]
        stdout: StdioCollector { onStreamFinished: { const d = parseFloat(text); if (!(d > 0)) { corte.cerrar(); return; } corte.dura = d; corte.fin = d; tira.running = true; cuadro.running = true; } }
    }
    Process {
        id: tira
        command: ["sh", "-c", 'mkdir -p "$2" && rm -f "$2"/* && for i in $(seq 0 $(($3 - 1))); do ffmpeg -nostdin -v error -y -ss "$(echo "$i $3 $4" | awk \'{print $1 / $2 * $3 * 0.99}\')" -i "$1" -frames:v 1 -vf scale=-2:120 "$2/t$i.jpg"; echo $i; done', "sh", corte.video, corte.carpeta, corte.cuadros, corte.dura]
        stdout: SplitParser { onRead: d => corte.hechos = parseInt(d) + 1 }
    }
    Process {
        id: cuadro
        property bool otra: false
        command: ["ffmpeg", "-nostdin", "-v", "error", "-y", "-ss", Math.min(corte.mirando, Math.max(0, corte.dura - 0.1)).toFixed(3), "-i", corte.video, "-frames:v", "1", "-vf", "scale=-2:'min(720,ih)'", corte.carpeta + "-grande.jpg"]
        onExited: { corte.vuelta++; if (otra) { otra = false; running = true; } }
    }
    Component.onDestruction: Quickshell.execDetached(["rm", "-rf", carpeta, carpeta + "-grande.jpg"])

    MouseArea { anchors.fill: parent; hoverEnabled: true }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 920)
        height: hoja.implicitHeight + 44
        radius: 10
        color: Tema.fondoMedio
        border.width: 1
        border.color: Tema.superficie
        focus: true
        Keys.onEscapePressed: corte.cerrar()
        Keys.onReturnPressed: corte.guardar("mp4")
        Column {
            id: hoja
            x: 22; y: 22
            width: parent.width - 44
            spacing: 14
            Item {
                width: parent.width; height: 34
                Letra { anchors.verticalCenter: parent.verticalCenter; text: "Recortar video"; osu: 22; peso: Font.Bold }
                BotonCaptura { anchors.right: parent.right; icono: "󰅖"; texto: "Cerrar"; onPulsado: corte.cerrar() }
            }
            Rectangle {
                width: parent.width
                height: Math.min(width * 9 / 16, corte.height - 340)
                color: "#000000"
                Image { anchors.fill: parent; fillMode: Image.PreserveAspectFit; cache: false; asynchronous: true; retainWhileLoading: true; source: corte.vuelta > 0 ? "file://" + corte.carpeta + "-grande.jpg?" + corte.vuelta : "" }
            }
            Item {
                id: pista
                width: parent.width
                height: 64
                readonly property real x1: corte.dura > 0 ? corte.inicio / corte.dura * width : 0
                readonly property real x2: corte.dura > 0 ? corte.fin / corte.dura * width : width
                Row {
                    anchors.fill: parent
                    Repeater {
                        model: corte.cuadros
                        Image {
                            required property int index
                            width: pista.width / corte.cuadros; height: pista.height
                            fillMode: Image.PreserveAspectCrop
                            clip: true
                            cache: false
                            source: corte.hechos > index ? "file://" + corte.carpeta + "/t" + index + ".jpg" : ""
                        }
                    }
                }
                Rectangle { width: pista.x1; height: parent.height; color: "#b0000000" }
                Rectangle { x: pista.x2; width: parent.width - x; height: parent.height; color: "#b0000000" }
                Rectangle { x: pista.x1; width: pista.x2 - x; height: parent.height; color: "transparent"; border.width: 3; border.color: Tema.acento; radius: 4 }
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        x: (index ? pista.x2 : pista.x1) - 6
                        width: 12; height: parent.height; radius: 4
                        color: Tema.acento
                        Rectangle { anchors.centerIn: parent; width: 2; height: 22; color: Tema.fondo }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -8
                    cursorShape: Qt.SizeHorCursor
                    property bool alFin: false
                    function ir(x) {
                        const t = Math.max(0, Math.min(corte.dura, (x - 8) / pista.width * corte.dura)), minimo = Math.min(0.2, corte.dura);
                        if (alFin) corte.fin = Math.max(t, corte.inicio + minimo); else corte.inicio = Math.min(t, corte.fin - minimo);
                        corte.mirando = alFin ? corte.fin : corte.inicio;
                    }
                    // Se mueve la orilla mas cercana a donde se toco.
                    onPressed: m => { alFin = Math.abs(m.x - 8 - pista.x2) < Math.abs(m.x - 8 - pista.x1); ir(m.x); }
                    onPositionChanged: m => ir(m.x)
                }
            }
            Item {
                width: parent.width; height: 36
                Letra { anchors.verticalCenter: parent.verticalCenter; text: corte.reloj(corte.inicio) + " – " + corte.reloj(corte.fin) + "   ·   dura " + corte.reloj(corte.fin - corte.inicio); osu: 16; peso: Font.DemiBold; tono: Tema.textoSuave }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    BotonCaptura { conTexto: true; icono: "󰵸"; texto: "Guardar GIF"; onPulsado: corte.guardar("gif") }
                    BotonCaptura { conTexto: true; principal: true; icono: "󰄬"; texto: "Guardar video"; onPulsado: corte.guardar("mp4") }
                }
            }
        }
    }
}
