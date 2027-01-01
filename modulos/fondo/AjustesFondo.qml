import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Seccion "Fondo" de los ajustes.
Scope {
    id: ajustes

    readonly property string tipo: Preferencias.leer("fondo.tipo", "triangulos")
    readonly property string imagen: Preferencias.leer("fondo.imagen", "")
    property string nota: ""

    function guardar(clave, v, fabrica) {
        Preferencias.poner(clave, v === fabrica ? undefined : v);
        NiriAspecto.escribir();
    }
    // Se cierran los ajustes para que se vea el selector; al elegir, regresan.
    function elegir() {
        nota = "";
        selector.running = true;
        Paneles.activo = "";
    }
    Process {
        id: selector
        command: ["python3", Quickshell.shellPath("modulos/fondo/elegir.py")]
        stdout: StdioCollector { id: ruta }
        stderr: StdioCollector { id: error }
        onExited: codigo => {
            const r = ruta.text.replace(/\n$/, "");
            if (codigo === 0 && r !== "") Preferencias.ponerVarias({ "fondo.imagen": r, "fondo.tipo": "imagen" });
            else if (error.text.trim() !== "") ajustes.nota = "No se pudo abrir la ventana de archivos.";
            Secciones.abrir("fondo");
        }
    }

    readonly property var parteNiri: NiriAspecto      // lo crea: escucha al importar o restablecer
    Component.onCompleted: Secciones.registrar("fondo", 20, bloque, "aspecto", "Fondo", "󰸉")
    Component.onDestruction: Secciones.quitar("fondo")

    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Fondo"
                icono: "󰸉"
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    etiqueta: "Tipo de fondo"
                    property string palabras: "wallpaper papel tapiz background imagen color triangulos"
                    opciones: [{ valor: "triangulos", texto: "Triángulos" }, { valor: "color", texto: "Color liso" }, { valor: "imagen", texto: "Imagen" }]
                    valor: ajustes.tipo
                    onElegido: v => ajustes.guardar("fondo.tipo", v, "triangulos")
                }
                Ajuste {
                    property bool disponible: ajustes.tipo === "triangulos"
                    readonly property real fuerza: Preferencias.leer("fondo.lineas", 1)
                    etiqueta: "Líneas"
                    palabras: "brillo fuerza triangulos lines brightness"
                    minimo: 0
                    maximo: 2
                    paso: 0.1
                    predeterminado: 1
                    valor: fuerza
                    textoValor: fuerza === 0 ? "sin líneas" : Math.round(fuerza * 100) + "%"
                    onMovido: v => ajustes.guardar("fondo.lineas", Math.round(v * 10) / 10, 1)
                }
                Ajuste {
                    property bool disponible: ajustes.tipo === "color"
                    readonly property real propio: Preferencias.leer("fondo.tono", 200)
                    etiqueta: "Tono"
                    palabras: "color hue"
                    minimo: 0
                    maximo: 360
                    paso: 5
                    predeterminado: 200
                    valor: propio
                    textoValor: Preferencias.cambiada("fondo.tono") ? Math.round(propio) + "°" : "el de fábrica"
                    tono: Qt.hsla((propio % 360) / 360, 0.8, 0.65, 1)
                    onMovido: v => ajustes.guardar("fondo.tono", Math.round(v), 200)
                }
                Ajuste {
                    property bool disponible: ajustes.tipo === "color"
                    readonly property real luz: Preferencias.leer("fondo.claridad", 0.15)
                    etiqueta: "Claridad"
                    palabras: "brillo luz oscuro brightness"
                    minimo: 0
                    maximo: 0.6
                    paso: 0.01
                    predeterminado: 0.15
                    valor: luz
                    textoValor: Math.round(luz * 100) + "%"
                    onMovido: v => ajustes.guardar("fondo.claridad", Math.round(v * 100) / 100, 0.15)
                }
                AjusteInterruptor {
                    property bool disponible: ajustes.tipo === "color"
                    etiqueta: "El mismo color en la vista general"
                    palabras: "niri overview backdrop espacios"
                    predeterminado: false
                    activo: Preferencias.leer("fondo.niri", false)
                    onCambiado: v => ajustes.guardar("fondo.niri", v, false)
                }
                AjusteBoton {
                    property bool disponible: ajustes.tipo === "imagen"
                    etiqueta: "Imagen"
                    palabras: "archivo foto elegir wallpaper picture file"
                    detalle: ajustes.imagen === "" ? "Sin imagen: se ven los triángulos." : ajustes.imagen.split("/").pop()
                    texto: "Elegir"
                    onPulsado: ajustes.elegir()
                }
                AjusteNota { visible: text !== ""; text: ajustes.nota }
                Selector {
                    property bool disponible: ajustes.tipo === "imagen"
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Acomodo"
                    palabras: "llenar ajustar centrar recortar fill fit center"
                    predeterminado: "llenar"
                    opciones: [{ valor: "llenar", texto: "Llenar la pantalla" }, { valor: "ajustar", texto: "Ajustar sin recortar" }, { valor: "centrar", texto: "Centrar" }]
                    valor: Preferencias.leer("fondo.acomodo", "llenar")
                    onElegido: v => ajustes.guardar("fondo.acomodo", v, "llenar")
                }
                Ajuste {
                    property bool disponible: ajustes.tipo === "imagen"
                    readonly property real cuanto: Preferencias.leer("fondo.oscurecer", 0)
                    etiqueta: "Oscurecer"
                    palabras: "atenuar dim darken"
                    predeterminado: 0
                    paso: 0.05
                    valor: cuanto
                    textoValor: Math.round(cuanto * 100) + "%"
                    onMovido: v => ajustes.guardar("fondo.oscurecer", Math.round(v * 100) / 100, 0)
                }
                Ajuste {
                    property bool disponible: ajustes.tipo === "imagen"
                    readonly property real cuanto: Preferencias.leer("fondo.desenfoque", 0)
                    etiqueta: "Desenfocar"
                    palabras: "borroso difuminar blur"
                    predeterminado: 0
                    paso: 0.05
                    valor: cuanto
                    textoValor: Math.round(cuanto * 100) + "%"
                    onMovido: v => ajustes.guardar("fondo.desenfoque", Math.round(v * 100) / 100, 0)
                }
            }
        }
    }
}
