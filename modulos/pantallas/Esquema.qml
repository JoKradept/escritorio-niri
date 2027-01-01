import QtQuick
import qs.nucleo
import "util.js" as Util

// Dibujo a escala de las pantallas encendidas. Se arrastran para moverlas.
Item {
    id: esquema

    property string seleccion: ""
    signal elegir(string id)
    // Al abrir el panel las medidas cambian varias veces: hasta que se calman no se anima.
    property bool quieto: false
    Timer { interval: 300; running: true; onTriggered: esquema.quieto = true }

    Forma {
        anchors.fill: parent
        z: -1
        inclinacion: 0        // es un plano: va recto, como el area de la tableta en osu!
        color: Tema.panel.fondoAlto
    }

    readonly property var encendidas: Servicio.pantallas.filter(p => p.encendida && p.geometria)
    readonly property var apagadas: Servicio.pantallas.filter(p => !p.encendida)

    readonly property real margen: 28
    readonly property var caja: {
        if (!encendidas.length) return { x: 0, y: 0, w: 1, h: 1 };
        let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
        for (const p of encendidas) {
            const g = p.geometria;
            x0 = Math.min(x0, g.x); y0 = Math.min(y0, g.y);
            x1 = Math.max(x1, g.x + g.width); y1 = Math.max(y1, g.y + g.height);
        }
        return { x: x0, y: y0, w: x1 - x0, h: y1 - y0 };
    }
    readonly property real factor: Math.min((width - 2 * margen) / caja.w,
                                            (height - 2 * margen - (apagadas.length ? 30 : 0)) / caja.h)
    readonly property real origenX: (width - caja.w * factor) / 2 - caja.x * factor
    readonly property real origenY: (height - (apagadas.length ? 30 : 0) - caja.h * factor) / 2 - caja.y * factor

    Repeater {
        model: esquema.encendidas

        Ficha {
            id: monitor
            required property var modelData
            readonly property var g: modelData.geometria
            readonly property bool elegido: modelData.id === esquema.seleccion
            readonly property var fuente: modelData.espejo
                ? Servicio.pantallas.find(o => o.id === modelData.espejo) ?? null : null
            property real dx: 0
            property real dy: 0

            // Arrastrando sigue al cursor de cerca; al soltarla se acomoda como iman.
            x: vaX.valor
            y: vaY.valor
            Resorte { id: vaX; meta: esquema.origenX + monitor.g.x * esquema.factor + monitor.dx + 2; fisico: true; respuesta: arrastre.pressed ? 0.09 : 0.3; freno: arrastre.pressed ? 1 : 1; animar: esquema.quieto }
            Resorte { id: vaY; meta: esquema.origenY + monitor.g.y * esquema.factor + monitor.dy + 2; fisico: true; respuesta: arrastre.pressed ? 0.09 : 0.3; freno: arrastre.pressed ? 1 : 1; animar: esquema.quieto }
            width: g.width * esquema.factor - 4
            height: g.height * esquema.factor - 4
            z: arrastre.pressed ? 10 : (elegido ? 5 : 1)
            inclinacion: 0        // es una pantalla real: va recta
            elegida: elegido
            tono: "#508daf"
            relleno: 1
            pulsable: false       // los clics los maneja `arrastre`

            // Textos que se encogen para caber, aunque la pantalla este girada.
            Column {
                anchors.centerIn: parent
                width: parent.width - 12
                spacing: 1
                clip: true

                Ajustado {
                    text: monitor.modelData.puerto
                    tipo: "subtitulo"
                    tono: monitor.elegido ? "#ffffff" : Tema.texto
                }
                Ajustado {
                    text: monitor.fuente ? "Espejo de " + monitor.fuente.puerto : Util.nombre(monitor.modelData)
                    tipo: "mini"
                    tono: monitor.elegido ? "#ffffff" : monitor.fuente ? Tema.panel.acento : Tema.panel.textoSuave
                }
                Ajustado {
                    visible: monitor.modelData.modo !== null
                    text: Util.textoRes(Util.partir(monitor.modelData.modo ?? "0x0@0").res)
                    tipo: "detalle"
                    tono: monitor.elegido ? "#ffffff" : Tema.panel.textoTenue
                }
                Ajustado {
                    visible: monitor.modelData.modo !== null
                    text: Util.textoHz(Util.partir(monitor.modelData.modo ?? "0x0@0").hz)
                    tipo: "detalle"
                    tono: monitor.elegido ? "#ffffff" : Tema.panel.textoTenue
                }
            }

            Icono {
                visible: monitor.modelData.principal
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 6
                text: "󰓎"
                tono: Tema.aviso
            }

            MouseArea {
                id: arrastre
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: esquema.encendidas.length > 1 ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
                                                           : Qt.PointingHandCursor
                property point inicio
                property bool movido: false

                onPressed: m => {
                    inicio = mapToItem(esquema, m.x, m.y);
                    movido = false;
                    esquema.elegir(monitor.modelData.id);
                }
                onPositionChanged: m => {
                    if (!pressed || esquema.encendidas.length < 2) return;
                    const p = mapToItem(esquema, m.x, m.y);
                    monitor.dx = p.x - inicio.x;
                    monitor.dy = p.y - inicio.y;
                    if (Math.abs(monitor.dx) + Math.abs(monitor.dy) > 4) movido = true;
                }
                onReleased: {
                    if (!movido) { monitor.dx = 0; monitor.dy = 0; return; }
                    const g = monitor.g;
                    const nx = g.x + monitor.dx / esquema.factor;
                    const ny = g.y + monitor.dy / esquema.factor;
                    const otras = esquema.encendidas.filter(p => p.id !== monitor.modelData.id);
                    const pos = Util.imantar(nx, ny, g.width, g.height, otras, Math.min(g.width, g.height) * 0.3);
                    // Se queda donde lo soltaste hasta que llegue el estado nuevo.
                    monitor.dx = (pos.x - g.x) * esquema.factor;
                    monitor.dy = (pos.y - g.y) * esquema.factor;
                    if (pos.x !== g.x || pos.y !== g.y)
                        Servicio.poner(monitor.modelData.id, { x: pos.x, y: pos.y });
                    else { monitor.dx = 0; monitor.dy = 0; }
                }
            }

            Connections {
                target: Servicio
                function onEstadoChanged() { monitor.dx = 0; monitor.dy = 0; }
            }
        }
    }

    // Pantallas apagadas, abajo.
    Row {
        visible: esquema.apagadas.length > 0
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 12
        spacing: 8

        Texto {
            anchors.verticalCenter: parent.verticalCenter
            text: "Apagadas:"
            tipo: "detalle"
        }
        Repeater {
            model: esquema.apagadas
            Chip {
                required property var modelData
                icono: modelData.laptop ? "󰌢" : "󰍹"
                texto: modelData.puerto
                pulsable: true
                elegido: modelData.id === esquema.seleccion
                onPulsado: esquema.elegir(modelData.id)
            }
        }
    }

    // Texto que se encoge para caber (pantallas giradas o pequenas).
    component Ajustado: Texto {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 8
    }
}
