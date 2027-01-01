import QtQuick
import QtQuick.Effects
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.nucleo

// El diseño de la aplicacion elegida: su fondo a pantalla completa (varios se turnan) y su cancion, como al
// elegir una cancion en osu!. Solo existe con "Diseño por aplicación" prendido (Super+O) y el menu abierto.
Item {
    id: fondo
    property var diseno: null               // { fondos: [rutas], cancion: ruta } o null
    property bool saliendo: false

    // Al pasar rapido por la lista no se carga nada: espera a que se quede en una.
    property var puesto: null
    property int turno: 0
    onDisenoChanged: calma.restart()
    Component.onCompleted: calma.restart()
    Timer { id: calma; interval: 200; onTriggered: { fondo.turno = 0; fondo.puesto = fondo.diseno; } }

    readonly property var fondos: puesto?.fondos ?? []
    readonly property string quiere: fondos.length ? "file://" + fondos[turno % fondos.length].split("/").map(encodeURIComponent).join("/") : ""
    Timer {
        running: fondo.fondos.length > 1 && !fondo.saliendo
        repeat: true
        interval: Preferencias.leer("aplicaciones.disenoCada", 10) * 1000
        onTriggered: fondo.turno++
    }

    readonly property real desenfoque: Juego.nitido ? 0 : Preferencias.leer("aplicaciones.disenoDesenfoque", 0)     // de todas las apps

    // Dos cuadros: el nuevo se carga en el que no se ve, y cuando esta listo se cruzan.
    property int cual: 0
    onQuiereChanged: {
        if (quiere === "") return;
        const c = cuadros.itemAt(1 - cual);
        c.ruta = quiere;
        c.revisar();
    }
    Repeater {
        id: cuadros
        model: 2
        Loader {
            id: cuadro
            required property int index
            property string ruta: ""
            readonly property bool seVe: fondo.quiere !== "" && fondo.cual === index
            readonly property int estado: item?.status ?? Image.Null
            function revisar() { if (estado === Image.Ready && ruta === fondo.quiere) fondo.cual = index; }
            onEstadoChanged: revisar()
            anchors.fill: parent
            active: ruta !== ""
            opacity: seVe && estado === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
            onOpacityChanged: if (opacity === 0 && !seVe && ruta !== fondo.quiere) ruta = ""     // suelta la memoria
            visible: opacity > 0
            layer.enabled: fondo.desenfoque > 0
            layer.effect: MultiEffect { blurEnabled: true; blur: fondo.desenfoque; blurMax: 48; autoPaddingEnabled: false }
            sourceComponent: /\.gif$/i.test(ruta) ? animada : quieta
            Component { id: animada; AnimatedImage { source: cuadro.ruta; fillMode: Image.PreserveAspectCrop; cache: false; asynchronous: true; paused: fondo.saliendo } }
            Component {
                id: quieta
                Image {
                    source: cuadro.ruta
                    // Se lee a la medida de la pantalla: nitida y sin gastar de mas. Desenfocada admite menos puntos.
                    readonly property real puntos: Screen.devicePixelRatio / (1 + 3 * fondo.desenfoque)
                    sourceSize: Qt.size(Math.ceil(fondo.width * puntos), Math.ceil(fondo.height * puntos))
                    fillMode: Image.PreserveAspectCrop
                    cache: false
                    asynchronous: true
                }
            }
        }
    }

    // ---- la cancion, repetida. Callada si ya suena un reproductor o se esta grabando.
    readonly property string cancion: saliendo || Paneles.grabando !== null || Sonidos.mudos.includes("aplicaciones.disenoVolumen") || Mpris.players.values.some(p => p.isPlaying) ? "" : puesto?.cancion ?? ""
    onCancionChanged: ponla()
    function ponla() {
        if (toca.running) { if (toca.ruta !== cancion) toca.running = false; }
        else if (cancion !== "") { toca.ruta = cancion; toca.desde = Date.now(); toca.running = true; }
    }
    Process {
        id: toca
        property string ruta: ""
        property double desde: 0
        command: ["pw-play", "--volume", (Preferencias.leer("aplicaciones.disenoVolumen", 40) / 100).toFixed(2),
            "-P", "{ node.name=escritorio-cancion application.name=\"Menú de aplicaciones\" state.restore-props=false }", ruta]
        // Al terminar vuelve a empezar; si duro nada, el archivo no sirve y no se insiste.
        onExited: if (ruta !== fondo.cancion || Date.now() - desde > 1000) fondo.ponla()
    }
}
