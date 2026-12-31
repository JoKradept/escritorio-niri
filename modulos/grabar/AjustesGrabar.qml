import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Lo de la captura en los ajustes (Super+O): las mismas opciones de AjustesCaptura, sobre el mismo
// estado (Captura y grabar.json), sin abrir la captura.
Scope {
    id: ajustes

    property var cap

    Component.onCompleted: Secciones.registrar("grabar", 50, bloque, "escritorio", "Grabar y capturar", "󰄄")
    Component.onDestruction: Secciones.quitar("grabar")

    // Lo que el equipo puede hacer; se pregunta al abrir los ajustes.
    property var hay: []
    Process {
        id: busca
        command: ["sh", "-c", 'command -v gpu-screen-recorder >/dev/null && echo video; command -v tesseract >/dev/null && echo leer; command -v zbarimg >/dev/null && echo qr; gpu-screen-recorder --list-v4l2-devices 2>/dev/null | grep -q . && echo camara']
        stdout: StdioCollector { onStreamFinished: ajustes.hay = text.split("\n").filter(x => x) }
    }
    function puede(funcion) {
        if (["leer", "qr", "camara"].includes(funcion)) return hay.includes(funcion);
        return !["pausa", "recortarVideo", "repetir"].includes(funcion) || hay.includes("video");
    }

    component Si: AjusteInterruptor {
        property string clave: ""
        predeterminado: ajustes.cap.fabrica[clave]
        activo: ajustes.cap.ajustes[clave] === true
        onCambiado: v => ajustes.cap.poner(clave, v)
    }
    component Lista: Selector {
        property string clave: ""
        Layout.fillWidth: true
        Layout.bottomMargin: empuje
        listaRecta: true
        predeterminado: ajustes.cap.fabrica[clave]
        valor: ajustes.cap.ajustes[clave]
        onElegido: v => ajustes.cap.poner(clave, v)
    }

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: busca.running = true
            Apartado {
                titulo: "Grabar y capturar"
                icono: "󰄄"
                Subtitulo { text: "Al aceptar la captura" }
                Si { etiqueta: "Guardar el archivo"; palabras: "screenshot captura save"; clave: "guardar" }
                Si { etiqueta: "Copiar la imagen"; palabras: "screenshot portapapeles copy"; clave: "copiar" }
                Subtitulo { text: "Al marcar la sección" }
                Si { etiqueta: "Capturar al soltar"; detalle: "Sin pasar por la edición"; palabras: "screenshot rápido"; clave: "soltar" }
                Si { etiqueta: "Recordar la última sección"; palabras: "screenshot región area"; clave: "recordar" }
                Si { etiqueta: "Velo claro"; detalle: "Lo de afuera se aclara en vez de oscurecerse"; palabras: "screenshot fondo"; clave: "veloClaro" }
                Lista {
                    property bool disponible: ajustes.cap.prendida("lupa")
                    etiqueta: "Lupa"
                    palabras: "zoom magnifier captura"
                    clave: "lupa"
                    opciones: [{ valor: "shift", texto: "Con Mayús" }, { valor: "siempre", texto: "Siempre" }]
                }
                Si { etiqueta: "Puntero en la foto"; palabras: "cursor ratón mouse pointer screenshot"; clave: "puntero" }
                Ajuste {
                    Layout.fillWidth: true
                    etiqueta: "Retraso"
                    palabras: "foto temporizador esperar delay timer screenshot"
                    minimo: 0
                    maximo: 60
                    paso: 1
                    predeterminado: 0
                    valor: ajustes.cap.ajustes.retraso
                    textoValor: valor === 0 ? "sin retraso" : valor + " s"
                    onMovido: v => ajustes.cap.poner("retraso", Math.round(v))
                }
            }
            Apartado {
                parte: true
                titulo: "Archivos de captura"
                icono: "󰉋"
                AjusteTexto {
                    etiqueta: "Carpeta"
                    palabras: "screenshot folder directorio captura"
                    anchoCampo: 260
                    pista: "Imágenes / Screenshots"
                    valor: ajustes.cap.ajustes.carpeta
                    onCambiado: v => ajustes.cap.poner("carpeta", v)
                }
                AjusteTexto {
                    etiqueta: "Nombre"
                    palabras: "screenshot archivo filename captura"
                    anchoCampo: 260
                    pista: ajustes.cap.fabrica.nombre
                    valor: ajustes.cap.ajustes.nombre
                    onCambiado: v => ajustes.cap.poner("nombre", v || ajustes.cap.fabrica.nombre)
                }
                AjusteNota { text: "%Y año · %m mes · %d día · %H hora · %M minuto · %S segundo" }
                Lista {
                    etiqueta: "Formato"
                    palabras: "png jpg webp screenshot format captura"
                    clave: "formato"
                    opciones: [{ valor: "png", texto: "PNG" }, { valor: "jpg", texto: "JPG" }, { valor: "webp", texto: "WebP" }]
                }
            }
            Apartado {
                id: video
                parte: true
                titulo: "Video"
                icono: "󰕧"
                readonly property bool hayVideo: ajustes.hay.includes("video")
                readonly property bool hayCamara: ajustes.puede("camara") && ajustes.cap.prendida("camara")
                Si { property bool disponible: video.hayVideo; etiqueta: "Puntero en el video"; palabras: "grabar cursor ratón record pointer"; clave: "punteroVideo" }
                Si { property bool disponible: video.hayVideo; etiqueta: "Sonido del equipo"; palabras: "grabar audio record sound"; clave: "sonido" }
                Si { property bool disponible: video.hayVideo; etiqueta: "Micrófono"; palabras: "grabar voz record microphone"; clave: "microfono" }
                Si { property bool disponible: video.hayVideo; etiqueta: "Respetar apps ocultas"; detalle: "Las que marcaste con «Ocultar al compartir» no salen"; palabras: "grabar privado privacidad record"; clave: "privado" }
                Si { property bool disponible: video.hayVideo && video.hayCamara; etiqueta: "Mi cámara en la esquina"; detalle: "Se prende solo mientras grabas"; palabras: "grabar webcam record camera"; clave: "conCamara" }
                Lista {
                    property bool disponible: video.hayVideo && video.hayCamara && ajustes.cap.ajustes.conCamara
                    etiqueta: "Esquina de la cámara"
                    palabras: "webcam camera abajo"
                    clave: "camara"
                    opciones: [{ valor: "izquierda", texto: "Abajo a la izquierda" }, { valor: "derecha", texto: "Abajo a la derecha" }]
                }
                Lista {
                    property bool disponible: video.hayVideo && ajustes.cap.prendida("repetir")
                    etiqueta: "Repetición de 30 s"
                    palabras: "replay clip guardar lo último record"
                    clave: "repetir"
                    opciones: [{ valor: "", texto: "Apagada" }].concat(Array.from(Quickshell.screens).map(p => ({ valor: p.name, texto: "Pantalla " + p.name })))
                }
            }
            Apartado {
                parte: true
                titulo: "Funciones de la captura"
                icono: "󰒓"
                Repeater {
                    model: ajustes.cap.herramientas.filter(h => !h.fija).concat(ajustes.cap.extras, ajustes.cap.funciones)
                    AjusteInterruptor {
                        required property var modelData
                        property bool disponible: ajustes.puede(modelData.v)
                        etiqueta: modelData.t
                        detalle: modelData.d ?? ""
                        palabras: "captura herramienta screenshot tool"
                        predeterminado: true
                        activo: ajustes.cap.prendida(modelData.v)
                        onCambiado: v => ajustes.cap.prender(modelData.v, v)
                    }
                }
            }
        }
    }
}
