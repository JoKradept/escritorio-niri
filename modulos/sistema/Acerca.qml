import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Con que corre este escritorio, para pedir ayuda, y los creditos.
Scope {
    id: yo

    property var datos: []          // [{ nombre, valor }]
    property string qtViejo: ""     // Qt con el que se compilo Quickshell, si es otro
    property bool copiado: false

    Component.onCompleted: Secciones.registrar("acerca", 30, bloque, "ayuda", "Acerca de", "󰋽")
    Component.onDestruction: Secciones.quitar("acerca")

    function copiar() {
        Quickshell.execDetached(["wl-copy", datos.map(d => d.nombre + ": " + d.valor.replace(/\n/g, ", ")).join("\n")]);
        copiado = true;
    }
    Process {
        id: lector
        command: ["python3", Quickshell.shellPath("modulos/sistema/equipo.py"), "" + Quickshell.processId]
        stdout: StdioCollector {
            onStreamFinished: { try { const d = JSON.parse(text); yo.datos = d.datos; yo.qtViejo = d.qtViejo; } catch (e) {} }
        }
    }

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { yo.copiado = false; lector.running = true; }
            Apartado {
                titulo: "Acerca de"
                icono: "󰋽"
                Repeater {
                    model: yo.datos
                    AjusteDato {
                        required property var modelData
                        etiqueta: modelData.nombre
                        valor: modelData.valor
                        palabras: "about version info sistema"
                    }
                }
                AjusteNota {
                    visible: yo.qtViejo !== ""
                    text: "Quickshell se compiló con Qt " + yo.qtViejo + " y tu sistema ya usa otro. Puede cerrarse solo: hay que reinstalarlo."
                    tono: Tema.naranja
                }
                AjusteBoton {
                    etiqueta: "Copiar estos datos"
                    detalle: "Sin tu nombre ni el de tu equipo"
                    palabras: "copy about version info"
                    texto: yo.copiado ? "Copiado" : "Copiar todo"
                    onPulsado: yo.copiar()
                }
                AjusteBoton {
                    etiqueta: "Créditos"
                    detalle: "El diseño sigue a osu!(lazer), de ppy Pty Ltd (licencia MIT)."
                    palabras: "osu licencia license credits"
                    texto: "Ver licencia"
                    onPulsado: { Paneles.activo = ""; Paneles.lanzar(["xdg-open", Quickshell.shellPath("nucleo/LICENCIA-osu.txt")]); }
                }
            }
        }
    }
}
