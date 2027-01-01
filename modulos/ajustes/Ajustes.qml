import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Modulo "ajustes": barra lateral con las secciones que aporta cada modulo (ver Secciones).
//   qs -c escritorio ipc call ajustes alternar
Lanzador {
    id: lanzador
    nombre: "ajustes"
    tarda: Movimiento.ms(600)
    encima: true
    property string bloque: ""          // y en que bloque
    property real sitio: -1             // donde iba el desplazamiento al mudarse de pantalla
    onAbiertoChanged: if (!abierto) { sitio = -1; Secciones.destino = ""; Secciones.regreso = ""; }

    // ---- Modulos: prender y apagar cada uno (modulos.json, que shell.qml vigila y recarga solo).
    // "entrada" no va aqui: se instala aparte. "ajustes" no se puede apagar desde si mismo.
    property var modulos: []            // [{ nombre, descripcion }] de modulos/*/modulo.json
    FileView {
        id: activos
        path: Quickshell.shellPath("modulos.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var encendidos: { try { return JSON.parse(activos.text()); } catch (e) { return {}; } }
    function ponerModulo(nombre, si) {
        const d = Object.assign({}, encendidos);
        d[nombre] = si;
        activos.setText(JSON.stringify(d, null, 2) + "\n");
    }
    Process {
        running: true
        command: ["sh", "-c", 'for f in "$1"/modulos/*/modulo.json; do tr "\\n" " " < "$f"; echo; done', "sh", Quickshell.shellPath("")]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = [];
                for (const linea of text.split("\n")) {
                    try { const m = JSON.parse(linea); if (m.nombre && m.nombre !== "entrada") l.push({ nombre: m.nombre, descripcion: m.descripcion ?? "" }); } catch (e) {}
                }
                lanzador.modulos = l.sort((a, b) => a.nombre.localeCompare(b.nombre));
            }
        }
    }
    Component.onCompleted: { Secciones.registrar("modulos", 99, bloqueModulos, "escritorio", "Módulos", "󰏗"); Secciones.registrar("niri", 0, bloqueNiri, "aspecto"); }
    Component.onDestruction: { Secciones.quitar("modulos"); Secciones.quitar("niri"); }
    // Arriba de todo, solo si hace falta: sin los include en config.kdl, o si niri no acepto un cambio.
    Component {
        id: bloqueNiri
        Bloque {
            Apartado {
                titulo: "Conectar con niri"
                icono: "󰌘"
                disponible: NiriAjustes.leido && (!NiriAjustes.enlazado || NiriAjustes.error !== "")
                AjusteNota { visible: text !== ""; alerta: true; text: NiriAjustes.error }
                AjusteBoton {
                    readonly property bool disponible: !NiriAjustes.enlazado
                    etiqueta: "Falta conectar con niri"
                    detalle: "Sin esto, los cambios de ventanas y teclado no se aplican. Agrega tres líneas a tu config.kdl y deja una copia."
                    palabras: "enlazar include config.kdl"
                    texto: "Conectar"
                    onPulsado: NiriAjustes.enlazar()
                }
            }
        }
    }
    Component {
        id: bloqueModulos
        Bloque {
            Apartado {
                titulo: "Módulos"
                icono: "󰏗"
                AjusteNota { text: "Prende o apaga partes del escritorio. El cambio se aplica al momento." }
                Repeater {
                    model: lanzador.modulos
                    AjusteInterruptor {
                        required property var modelData
                        etiqueta: modelData.nombre === "energia" ? "Energía" : modelData.nombre.charAt(0).toUpperCase() + modelData.nombre.slice(1)
                        activo: lanzador.encendidos[modelData.nombre] === true
                        habilitado: modelData.nombre !== "ajustes"
                        onCambiado: v => lanzador.ponerModulo(modelData.nombre, v)
                    }
                }
            }
        }
    }

    // Abre en una seccion: qs -c escritorio ipc call seccion abrir teclado
    IpcHandler { target: "seccion"; function abrir(nombre: string): void { Secciones.abrir(nombre); } }

    panel: Component {
        Lateral {
            id: lateral
            pantalla: lanzador.pantalla
            titulo: "Ajustes"
            subtitulo: "cambia el escritorio a tu gusto"
            conVolver: true
            onCerrar: lanzador.cerrar()
            onSaliendoChanged: Paneles.bajoBarra = !saliendo || Paneles.debajo !== ""
            onVolver: Secciones.regreso !== "" ? Paneles.abrir(Secciones.regreso) : lanzador.cerrar()

            // Solo se carga el grupo que se ve; al escribir en el buscador, todos, de a poco. Cargar
            // siempre todo costaba 1.2 s de procesador y 180 MB en cada apertura.
            secciones: Secciones.lista
            property string grupo: "aspecto"
            property bool todos: false
            onBuscaChanged: if (busca !== "") todos = true
            property string hacia: ""
            function llevar(nombre) {
                grupo = Secciones.lista.find(s => s.nombre === nombre)?.grupo ?? grupo;
                hacia = nombre;
                llegar.restart();
            }
            onPedir: nombre => llevar(nombre)

            Repeater {
                model: Secciones.lista
                Loader {
                    required property var modelData
                    Layout.fillWidth: true
                    readonly property bool suGrupo: modelData.grupo === lateral.grupo || modelData.nombre === "niri"
                    active: suGrupo || lateral.todos || modelData.nombre === Secciones.retenida
                    asynchronous: !suGrupo
                    sourceComponent: modelData.componente
                    visible: item !== null && item.hay
                    onLoaded: { item.nombre = modelData.nombre; item.grupo = modelData.grupo; item.lateral = lateral; }
                }
            }

            Binding { target: Secciones; property: "actual"; value: lateral.bloqueActivo ? lateral.bloqueActivo.nombre : "" }
            // Al abrir se espera un cuadro: las alturas todavia no son las finales.
            Timer { id: llegar; interval: 1; onTriggered: {
                lateral.irABloque(lateral.hacia, true);
                if (lanzador.sitio >= 0) lateral.irASitio(lanzador.sitio);
                lanzador.sitio = -1;
            } }
            Component.onCompleted: { if (Paneles.debajo === "") { Paneles.modos = []; Paneles.bajoBarra = true; } NiriAjustes.releer(); llevar(lanzador.sitio < 0 ? Secciones.destino : lanzador.bloque); }
            Connections { target: Secciones; function onSaltar() { lateral.llevar(Secciones.destino); } }
            Connections { target: lanzador; function onMudando() { lanzador.sitio = lateral.sitio; lanzador.bloque = Secciones.actual; } }
            Connections { target: lanzador; function onAbiertoChanged() { if (lanzador.abierto) lateral.llevar(lanzador.sitio < 0 ? Secciones.destino : lanzador.bloque); } }
        }
    }
}
