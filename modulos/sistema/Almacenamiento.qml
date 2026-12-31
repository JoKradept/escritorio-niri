import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Discos, papelera, miniaturas y paquetes. Se mide al abrir los ajustes, en otro proceso.
Scope {
    id: yo

    readonly property string programa: Quickshell.shellPath("modulos/sistema/disco.py")
    property var datos: null
    property string error: ""

    Component.onCompleted: Secciones.registrar("almacenamiento", 60, bloque, "sistema", "Almacenamiento", "󰋊")
    Component.onDestruction: Secciones.quitar("almacenamiento")

    function tam(b) {
        const u = ["B", "KiB", "MiB", "GiB", "TiB"];
        let i = 0;
        while (b >= 1024 && i < 4) { b /= 1024; i++; }
        return b.toFixed(i > 0 && b < 10 ? 1 : 0) + " " + u[i];
    }
    function leer() { lector.running = true; }
    function vaciar(que) {
        if (orden.running) return;
        error = "";
        orden.command = ["python3", programa, "vaciar", que];
        orden.running = true;
    }
    Process {
        id: lector
        command: ["python3", yo.programa, "medir"]
        stdout: StdioCollector { onStreamFinished: { try { yo.datos = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: orden
        stderr: StdioCollector { id: err }
        onExited: codigo => {
            if (codigo !== 0) yo.error = err.text.trim().split("\n").pop() || "No se pudo borrar";
            yo.leer();
        }
    }

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { yo.error = ""; yo.leer(); }
            Apartado {
                titulo: "Almacenamiento"
                icono: "󰋊"
                AjusteNota { text: "Midiendo…"; visible: yo.datos === null }
                Repeater {
                    model: yo.datos?.discos ?? []
                    AjusteDato {
                        required property var modelData
                        etiqueta: modelData.punto === "/" ? "Sistema" : modelData.punto
                        valor: yo.tam(modelData.usado) + " de " + yo.tam(modelData.total) + " usados"
                        palabras: "disco disk espacio space storage " + modelData.punto
                    }
                }
                AjusteNota { text: yo.error; visible: text !== ""; tono: Tema.naranja }
                AjusteBoton {
                    etiqueta: "Papelera"
                    detalle: !yo.datos ? "Midiendo…" : yo.datos.cosas === 0 ? "Vacía" : yo.datos.cosas + (yo.datos.cosas === 1 ? " elemento · " : " elementos · ") + yo.tam(yo.datos.papelera)
                    palabras: "trash basura vaciar borrar"
                    texto: "Vaciar"
                    confirmar: true
                    pregunta: "¿Borrar todo?"
                    tono: Tema.rosa
                    habilitado: (yo.datos?.cosas ?? 0) > 0
                    onPulsado: yo.vaciar("papelera")
                }
                AjusteBoton {
                    etiqueta: "Miniaturas guardadas"
                    detalle: !yo.datos ? "Midiendo…" : yo.tam(yo.datos.miniaturas) + " · se vuelven a crear solas"
                    palabras: "thumbnails cache borrar"
                    texto: "Borrar"
                    confirmar: true
                    habilitado: (yo.datos?.miniaturas ?? 0) > 0
                    onPulsado: yo.vaciar("miniaturas")
                }
                AjusteDato {
                    property bool disponible: yo.datos !== null && yo.datos.pacman !== null
                    etiqueta: "Paquetes descargados"
                    valor: yo.tam(yo.datos?.pacman ?? 0)
                    palabras: "pacman cache limpiar"
                }
                AjusteNota {
                    visible: yo.datos !== null && yo.datos.pacman !== null
                    text: "Para liberar ese espacio, en una terminal: sudo pacman -Sc"
                }
                AjusteDato {
                    property bool disponible: yo.datos !== null && yo.datos.huerfanos !== null
                    etiqueta: "Paquetes que ya nada usa"
                    valor: String(yo.datos?.huerfanos?.length ?? 0)
                    palabras: "huerfanos orphans pacman"
                }
                AjusteNota {
                    visible: (yo.datos?.huerfanos?.length ?? 0) > 0
                    text: "Revísalos con «pacman -Qtd». Para quitarlos: sudo pacman -Rns $(pacman -Qtdq)"
                }
            }
        }
    }
}
