import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo
import "util.js" as Util

// Modulo "pantallas": acomodar monitores, dentro de los ajustes. Atajo: Super+P.
//   qs -c escritorio ipc call pantallas alternar
// El atajo solo abre y cierra: nunca cambia de modo (una vez apago los monitores sin querer).
Scope {
    id: modulo
    property var plegadas: []           // pantallas con sus controles plegados
    Component.onCompleted: Secciones.registrar("pantallas", 20, bloque, "dispositivos", "Pantallas", "󰍹")
    Component.onDestruction: Secciones.quitar("pantallas")
    // La pregunta de conservar los cambios se ve en cualquier seccion.
    Binding { target: Secciones; property: "retenida"; value: Servicio.pendiente ? "pantallas" : "" }

    IpcHandler {
        target: "pantallas"
        function alternar(): void {
            if (Paneles.activo === "ajustes" && Secciones.destino === "pantallas") Paneles.quitar("ajustes");
            else Secciones.abrir("pantallas");
        }
        function abrir(): void { Secciones.abrir("pantallas"); }
    }

    Identificar { id: identificar }

    Component {
        id: bloque
        Bloque {
            id: menu
            onAceptar: if (Servicio.pendiente) Servicio.confirmar()

            property string seleccion: ""
            readonly property var elegida: {
                const lista = Servicio.pantallas;
                return lista.find(p => p.id === seleccion) ?? lista.find(p => p.principal)
                    ?? lista.find(p => p.encendida) ?? lista[0] ?? null;
            }
            readonly property var nada: ({ id: "", puerto: "", modos: [], encendida: false, principal: false,
                                           vrr: false, vrr_disponible: false, laptop: false })
            readonly property var p: elegida ?? nada

            // Siempre a la vista: si no se confirma, el servicio regresa los cambios.
            pie: Component {
                ColumnLayout {
                    spacing: 0
                    Nota {
                        Layout.leftMargin: 12
                        Layout.rightMargin: 22
                        Layout.topMargin: mostrar ? 12 : 0
                        Layout.bottomMargin: mostrar ? 12 : 0
                        alerta: true
                        mostrar: Servicio.pendiente
                        texto: "¿Conservar los cambios? Si no contestas, todo regresa solo en " + Servicio.restante + " s."
                        BotonAjuste { Layout.fillWidth: true; Layout.preferredWidth: 1; texto: "Deshacer"; tono: "#cc3378"; onPulsado: Servicio.deshacer() }
                        BotonAjuste { Layout.fillWidth: true; Layout.preferredWidth: 1; texto: "Conservar"; onPulsado: Servicio.confirmar() }
                    }
                }
            }

            Apartado {
                titulo: "Pantallas"
                icono: "󰍹"
                Nota {
                    mostrar: !Servicio.conectado
                    alerta: true
                    texto: "No hay conexión con el servicio pantallas. Revisa: systemctl --user status pantallas"
                }
                Nota {
                    mostrar: Servicio.error !== ""
                    alerta: true
                    texto: Servicio.error
                }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    property bool disponible: Servicio.modos.length > 0
                    etiqueta: "Modo"
                    opciones: Servicio.modos
                    valor: Servicio.modoActual
                    onElegido: v => Servicio.modo(v)
                }
                Subtitulo { text: "Acomodo" }
                Esquema {
                    property bool disponible: Servicio.estado !== null
                    property string etiqueta: "Acomodo"         // para el buscador
                    Layout.fillWidth: true
                    Layout.preferredHeight: 250
                    seleccion: menu.p.id
                    onElegir: id => menu.seleccion = id
                }
                BotonAjuste {
                    Layout.fillWidth: true
                    property string etiqueta: "Identificar pantallas"
                    texto: "Identificar pantallas"
                    onPulsado: identificar.mostrar()
                }
                BotonAjuste {
                    Layout.fillWidth: true
                    property string etiqueta: "Principal"
                    texto: menu.p.principal ? menu.p.puerto + " es la principal" : "Hacer principal " + menu.p.puerto
                    habilitado: !menu.p.principal && menu.p.encendida && !Servicio.pendiente
                    onPulsado: Servicio.principal(menu.p.id)
                }
                Nota { property string etiqueta: texto; texto: "Arrastra una pantalla para moverla. Si apagas la principal, otra toma su lugar." }

                // Una por pantalla. El modelo son los nombres: si fueran los datos, cada cambio de
                // estado las crearia de nuevo y se perderian la animacion y la lista abierta.
                Repeater {
                    model: ScriptModel { values: Servicio.pantallas.map(p => p.id) }
                    Plegable {
                        id: monitor
                        required property string modelData
                        readonly property var p: Servicio.pantallas.find(p => p.id === modelData) ?? menu.nada
                        readonly property var actual: p.modo ? Util.partir(p.modo) : null
                        readonly property real escala: p.geometria ? p.geometria.scale : 1
                        // Pantallas que esta puede reflejar: encendidas, distintas y que no sean espejo de otra.
                        readonly property var fuentes: Servicio.pantallas.filter(o => o.id !== p.id && o.encendida && !o.espejo)
                        function poner(cambios) { Servicio.poner(p.id, cambios); }

                        titulo: "Pantalla: " + p.puerto + "  ·  " + Util.nombre(p)
                        Component.onCompleted: abierto = !modulo.plegadas.includes(modelData)
                        onAbiertoChanged: modulo.plegadas = modulo.plegadas.filter(i => i !== modelData).concat(abierto ? [] : [modelData])

                        AjusteInterruptor {
                            etiqueta: "Encendida"
                            activo: monitor.p.encendida
                            habilitado: !monitor.p.encendida || Servicio.pantallas.filter(o => o.encendida).length > 1
                            onCambiado: v => monitor.poner({ encendida: v })
                        }

                        Selector {
                            visible: monitor.p.encendida
                            Layout.fillWidth: true
                            Layout.bottomMargin: empuje
                            listaRecta: true
                            etiqueta: "Resolución"
                            opciones: Util.resoluciones(monitor.p)
                            valor: monitor.actual ? monitor.actual.res : ""
                            onElegido: res => monitor.poner({ modo: Util.frecuencias(monitor.p, res)[0].valor })
                        }
                        Selector {
                            visible: monitor.p.encendida
                            Layout.fillWidth: true
                            Layout.bottomMargin: empuje
                            listaRecta: true
                            etiqueta: "Frecuencia"
                            opciones: monitor.actual ? Util.frecuencias(monitor.p, monitor.actual.res) : []
                            valor: monitor.p.modo
                            onElegido: modo => monitor.poner({ modo: modo })
                        }
                        Selector {
                            Layout.fillWidth: true
                            Layout.bottomMargin: empuje
                            visible: monitor.p.encendida
                            etiqueta: "Escala"
                            opciones: {
                                const base = [1, 1.25, 1.5, 1.75, 2];
                                if (!base.includes(monitor.escala)) base.push(monitor.escala);
                                return base.sort((a, b) => a - b).map(v => ({ valor: v, texto: v * 100 + "%" }));
                            }
                            valor: monitor.escala
                            onElegido: v => monitor.poner({ escala: v })
                        }
                        Selector {
                            Layout.fillWidth: true
                            Layout.bottomMargin: empuje
                            visible: monitor.p.encendida
                            etiqueta: "Rotación"
                            opciones: [{ valor: "normal", texto: "0°" }, { valor: "90", texto: "90°" }, { valor: "180", texto: "180°" }, { valor: "270", texto: "270°" }]
                            valor: Util.rotacion(monitor.p.geometria)
                            onElegido: v => monitor.poner({ rotacion: v })
                        }
                        Selector {
                            visible: monitor.p.encendida && monitor.fuentes.length > 0
                            Layout.fillWidth: true
                            Layout.bottomMargin: empuje
                            listaRecta: true
                            etiqueta: "Reflejar otra pantalla"
                            opciones: [{ valor: "", texto: "Ninguna" }].concat(monitor.fuentes.map(f => ({ valor: f.id, texto: f.puerto + "  ·  " + Util.nombre(f) })))
                            valor: monitor.p.espejo ?? ""
                            onElegido: v => monitor.poner({ espejo: v === "" ? null : v })
                        }
                        AjusteInterruptor {
                            visible: monitor.p.encendida && monitor.p.vrr_disponible
                            etiqueta: "Frecuencia variable (VRR)"
                            activo: monitor.p.vrr
                            onCambiado: v => monitor.poner({ vrr: v })
                        }
                    }
                }
            }
        }
    }
}
