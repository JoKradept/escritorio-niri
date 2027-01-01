import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Ventanita de conexiones: el cable, las redes WiFi (iwd: conectarse, tambien con un QR de la camara), al
// pedirlo el QR para compartir, el hotspot, el Bluetooth y las VPN y servicios (WireGuard, Tailscale).
// No sale en lo que se graba o comparte, salvo que se prenda en los ajustes; con el QR, nunca (lleva la contrasena).
Cajon {
    id: panel
    ancho: cols.dos ? 700 : 360

    signal cerrar
    property var con
    property var wifi: null
    readonly property bool hayWifi: wifi !== null && wifi.estacion !== ""
    readonly property bool hayTarjeta: wifi !== null && wifi.dispositivo !== ""
    readonly property var redes: (wifi?.redes ?? []).slice(0, 14)
    property string pidiendo: ""        // red a la que se quiere entrar (pide contrasena)
    readonly property var cables: con.interfaces.filter(i => i.tipo === "cable")
    readonly property bool enTailscale: con.tailscale?.estado === "Running"
    readonly property var pares: enTailscale ? con.tailscale.pares : []
    property bool todosLosPares: false  // tambien los desconectados

    // Prendido esconde lo inalambrico: al apagarlo vuelve como estaba.
    Rubro {
        visible: panel.con.hayAntenas
        titulo: "Modo avión"
        interruptor: true
        prendido: panel.con.avion
        ocupado: panel.con.cambiandoAvion
        confirmar: !prendido && (panel.con.salida?.tipo === "wifi" || hotspot.conGente)
        pregunta: hotspot.conGente ? hotspot.cortar : "¿Cortar tu internet?"
        falla: panel.con.errorAvion
        onAlternado: panel.con.ponerAvion(!prendido, panel.wifi?.encendido ? panel.wifi.rutaTarjeta : "")
        NotaCajon { text: panel.con.avionFisico ? "Lo apagó la tecla o el interruptor de tu computadora: se prende desde ahí." : "WiFi, hotspot y Bluetooth apagados. El cable sigue funcionando." }
    }

    Columnas {
        id: cols
        izquierda: [
            Rubro {
                titulo: "Cable"
                cuenta: prendido ? panel.cables.length : -1
                interruptor: panel.cables.length > 0
                prendido: panel.cables.some(i => i.encendida)
                ocupado: panel.con.cambiandoCable
                confirmar: prendido && panel.con.salida?.tipo === "cable"
                pregunta: "¿Cortar tu internet?"
                falla: panel.con.errorCable
                onAlternado: panel.con.ponerCable(!prendido)
                NotaCajon { visible: panel.cables.length === 0; text: "No hay puertos de cable." }
                Repeater {
                    model: panel.cables
                    Renglon {
                        required property var modelData
                        pulsable: false
                        icono: "󰈀"
                        texto: modelData.nombre
                        detalle: modelData.nombre === panel.con.principal ? "Conectado · " + modelData.ip
                               : !modelData.encendida ? "Apagado"
                               : modelData.arriba ? "Encendido · " + (modelData.ip || "sin dirección") : "Sin conexión"
                        elegida: modelData.nombre === panel.con.principal
                    }
                }
            },
            // ---- WiFi
            Rubro {
                visible: panel.hayTarjeta && !panel.con.avion
                titulo: "WiFi"
                interruptor: true
                prendido: (panel.wifi?.encendido ?? false) && !(panel.wifi?.hotspotActivo ?? false)
                ocupado: panel.wifi?.cambiando ?? false
                // Una sola tarjeta: prender el WiFi apaga el hotspot, y al reves.
                confirmar: prendido ? panel.con.salida?.tipo === "wifi" : hotspot.conGente
                pregunta: prendido ? "¿Cortar tu internet?" : hotspot.cortar
                falla: panel.wifi?.errorHotspot ? "" : panel.wifi?.error ?? ""
                onAlternado: panel.wifi.ponerWifi(!prendido)
                Renglon {
                    visible: panel.wifi?.leyendo ?? false
                    icono: "󰄀"
                    texto: "Leyendo QR…"
                    detalle: "Apunta la cámara al QR de la red"
                    elegida: true
                    tono: Tema.amarillo
                    onPulsada: panel.wifi.pararQr()
                }
                Component {
                    id: cRed
                    ColumnLayout {
                        id: red
                        required property var modelData
                        readonly property bool pide: panel.pidiendo === modelData.nombre
                        Layout.fillWidth: true
                        spacing: 4
                        Renglon {
                            icono: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.max(0, red.modelData.senal)]
                            texto: red.modelData.nombre
                            detalle: red.modelData.conectada ? "Conectada · clic para salir"
                                   : red.modelData.conocida ? "Guardada" : red.modelData.tipo === "open" ? "Abierta" : "Con contraseña"
                            elegida: red.modelData.conectada
                            onPulsada: {
                                const r = red.modelData;
                                if (r.conectada) panel.wifi.desconectar();
                                else if (r.conocida || r.tipo === "open") panel.wifi.conectar(r.nombre, "");
                                else panel.pidiendo = red.pide ? "" : r.nombre;
                            }
                            accesorios: [
                                BotonFila {
                                    visible: red.modelData.conectada
                                    icono: "󰐲"; texto: "Compartir con QR"
                                    onPulsado: panel.wifi.compartir(red.modelData.nombre)
                                },
                                BotonFila {
                                    visible: red.modelData.conocida
                                    icono: "󰆴"; texto: "Olvidar esta red"
                                    onPulsado: panel.wifi.olvidar(red.modelData)
                                }
                            ]
                        }
                        RowLayout {
                            visible: red.pide
                            Layout.fillWidth: true
                            spacing: 4
                            CampoCajon {
                                id: claveNueva
                                onAceptado: entrar.pulsado()
                                onVisibleChanged: if (visible) enfocar(); else limpiar()
                            }
                            BotonCajon {
                                id: entrar
                                texto: "Entrar"
                                enabled: claveNueva.texto !== ""
                                onPulsado: { if (claveNueva.texto === "") return; panel.wifi.conectar(red.modelData.nombre, claveNueva.texto); panel.pidiendo = ""; }
                            }
                        }
                    }
                }
                // ScriptModel: al releer la lista no se rehace lo que sigue igual (se perdia la contrasena a medio escribir).
                Repeater { model: ScriptModel { values: panel.redes.filter(r => r.conectada); objectProp: "ruta" } delegate: cRed }
                Rubro {
                    anidado: true
                    visible: panel.hayWifi
                    titulo: panel.wifi?.conectada ? "Otras redes" : "Redes"
                    recogido: titulo === "Otras redes"     // sin conexion, es lo que se viene a buscar
                    cuenta: otras.length
                    id: seccionRedes
                    readonly property var otras: panel.redes.filter(r => !r.conectada)
                    Repeater { model: ScriptModel { values: seccionRedes.otras; objectProp: "ruta" } delegate: cRed }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        BotonCajon { Layout.fillWidth: true; texto: panel.wifi?.buscando ? "Buscando…" : "Buscar redes"; onPulsado: panel.wifi.escanear() }
                        BotonCajon { Layout.fillWidth: true; texto: panel.wifi?.leyendo ? "Cancelar" : "Leer un QR"; onPulsado: panel.wifi.leyendo ? panel.wifi.pararQr() : panel.wifi.leerQr() }
                    }
                }
            },
            // ---- el QR para que otro telefono o equipo se conecte (WiFi o hotspot), o la contrasena que falta
            Rubro {
                visible: (panel.wifi?.qr ?? "") !== "" || (panel.wifi?.faltaClave ?? false)
                titulo: "QR · " + (panel.wifi?.compartiendo ?? "")
                plegable: false
                acciones: [{ texto: "Ocultar", hacer: () => panel.wifi.cerrarQr() }]
                // La contrasena no estaba en el llavero (la red se guardo fuera de la barra).
                NotaCajon {
                    visible: panel.wifi?.faltaClave ?? false
                    text: "Escribe la contraseña de " + (panel.wifi?.compartiendo ?? "") + " una vez: se guarda en tu llavero para las próximas."
                }
                RowLayout {
                    visible: panel.wifi?.faltaClave ?? false
                    Layout.fillWidth: true
                    spacing: 4
                    CampoCajon {
                        id: claveCompartir
                        onAceptado: hacer.pulsado()
                        onVisibleChanged: if (visible) enfocar(); else limpiar()
                    }
                    BotonCajon {
                        id: hacer
                        texto: "Hacer QR"
                        enabled: claveCompartir.texto !== ""
                        onPulsado: if (claveCompartir.texto !== "") panel.wifi.compartirCon(claveCompartir.texto)
                    }
                }
                Image {
                    visible: (panel.wifi?.qr ?? "") !== ""
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 200
                    Layout.preferredHeight: 200
                    source: panel.wifi?.qr ?? ""
                    fillMode: Image.PreserveAspectFit
                    smooth: false
                    cache: false
                }
                NotaCajon { visible: (panel.wifi?.qr ?? "") !== ""; horizontalAlignment: Text.AlignHCenter; text: "Escanéalo con la cámara del teléfono" }
            },
            // ---- hotspot: compartir el internet (del cable) por WiFi
            Rubro {
                visible: panel.hayTarjeta && !panel.con.avion
                id: hotspot
                titulo: "Hotspot"
                readonly property bool activo: panel.wifi?.hotspotActivo ?? false
                interruptor: panel.wifi?.hotspotListo ?? false
                prendido: activo
                ocupado: panel.wifi?.cambiando ?? false
                readonly property int gente: activo ? panel.wifi.conectados : 0
                readonly property bool conGente: gente > 0
                readonly property string cortar: gente === 1 ? "¿Desconectar a 1?" : "¿Desconectar a los " + gente + "?"
                confirmar: activo ? conGente : panel.con.salida?.tipo === "wifi"
                pregunta: activo ? cortar : "¿Cortar tu internet?"
                falla: panel.wifi?.errorHotspot ? panel.wifi.error : ""
                onAlternado: activo ? panel.wifi.apagarHotspot() : panel.wifi.prenderHotspot()
                acciones: activo ? [{ texto: "Ver QR", hacer: () => panel.wifi.compartirHotspot() }] : []
                NotaCajon {
                    text: !hotspot.interruptor ? "Prepáralo una vez: sudo " + Quickshell.shellPath("modulos/barra/sistema/instalar-hotspot.sh")
                        : hotspot.gente === 0 ? "Nadie conectado." : hotspot.gente === 1 ? "1 aparato conectado." : hotspot.gente + " aparatos conectados."
                }
                NotaCajon { visible: hotspot.interruptor; Layout.topMargin: 4; text: "Nombre"; tono: Tema.panel.contenido }
                CampoCajon { id: nombreHotspot; visible: hotspot.interruptor; secreto: false; texto: panel.wifi?.hotspotNombre ?? ""; pista: "Nombre del hotspot" }
                NotaCajon { visible: hotspot.interruptor; text: "Contraseña"; tono: Tema.panel.contenido }
                CampoCajon { id: claveHotspot; visible: hotspot.interruptor; texto: panel.wifi?.hotspotClave ?? ""; pista: "8 o más letras" }
                // Los cambios piden volver a levantarlo.
                BotonCajon {
                    visible: hotspot.interruptor && (nombreHotspot.texto !== panel.wifi.hotspotNombre || claveHotspot.texto !== panel.wifi.hotspotClave)
                    enabled: nombreHotspot.texto !== "" && claveHotspot.texto.length >= 8
                    Layout.fillWidth: true
                    texto: claveHotspot.texto.length < 8 ? "La contraseña necesita 8 letras" : "Guardar y reiniciar el hotspot"
                    onPulsado: { if (!enabled) return; panel.wifi.guardarHotspot(nombreHotspot.texto, claveHotspot.texto); panel.wifi.prenderHotspot(); }
                }
            }
        ]
        derecha: [
            Dispositivos { visible: !panel.con.avion },
            // ---- VPN: Tailscale (dentro, sus equipos; los desconectados, al pedirlos) y los tuneles de WireGuard
            Rubro {
                visible: panel.con.hayWg || panel.con.nombresWg.length > 0 || panel.con.tailscale !== null
                titulo: "VPN"
                acciones: panel.con.hayWg && !panel.con.agregandoTunel ? [{ texto: "Agregar", hacer: () => { panel.con.agregarTunel(); panel.cerrar(); } }] : []
                ayuda: panel.con.hayWg && panel.con.tuneles.length === 0 ? "WireGuard: elige el archivo .conf de tu servidor" : ""
                Rubro {
                    anidado: true
                    visible: panel.con.tailscale !== null
                    titulo: "Tailscale"
                    interruptor: true
                    prendido: panel.enTailscale
                    ocupado: panel.con.cambiandoVpn === "tailscale"
                    confirmar: prendido
                    pregunta: "¿Cortar la VPN?"
                    falla: panel.con.errorVpnDe === "tailscale" ? panel.con.errorVpn : ""
                    onAlternado: panel.con.ponerVpn("tailscale", !prendido)
                    Renglon {
                        pulsable: false
                        icono: "󰖂"
                        texto: "Esta computadora"
                        detalle: "Conectado · " + (panel.con.tailscale?.ip ?? "")
                        elegida: true
                    }
                    Rubro {
                        anidado: true
                        visible: panel.pares.length > 0
                        readonly property int lejos: panel.pares.filter(p => !p.en_linea).length
                        titulo: "Dispositivos conectados"
                        recogido: true
                        cuenta: panel.pares.length - lejos
                        acciones: lejos > 0 ? [{ texto: panel.todosLosPares ? "Ver menos" : "Ver todos", hacer: () => panel.todosLosPares = !panel.todosLosPares }] : []
                        Repeater {
                            model: panel.pares.filter(p => p.en_linea).concat(panel.todosLosPares ? panel.pares.filter(p => !p.en_linea) : [])
                            Renglon {
                                required property var modelData
                                pulsable: false
                                enabled: modelData.en_linea
                                icono: modelData.en_linea ? "󰍹" : "󰶐"
                                texto: modelData.nombre
                                detalle: modelData.en_linea ? "" : "Desconectado"
                            }
                        }
                    }
                }
                // ScriptModel: la red se relee cada 10 s y no debe rehacer la pastilla a medio confirmar.
                Repeater {
                    model: ScriptModel { values: panel.con.nombresWg }
                    Rubro {
                        id: tunel
                        required property string modelData
                        readonly property var red: panel.con.interfaces.find(i => i.nombre === modelData && i.arriba) ?? null
                        readonly property bool choca: panel.con.choca(modelData)
                        anidado: true
                        titulo: "WireGuard · " + modelData
                        interruptor: true
                        prendido: red !== null
                        ocupado: panel.con.cambiandoVpn === modelData
                        confirmar: prendido || choca
                        pregunta: prendido ? "¿Cortar la VPN?" : "¿Cortar tu red?"
                        falla: panel.con.errorVpnDe === modelData ? panel.con.errorVpn : ""
                        onAlternado: panel.con.ponerVpn(modelData, !prendido)
                        acciones: panel.con.tuneles.some(t => t.nombre === modelData) ? [{ texto: "Quitar", siempre: true, hacer: () => panel.con.quitarTunel(modelData) }] : []
                        Renglon {
                            pulsable: false
                            icono: "󰦝"
                            texto: "Esta computadora"
                            detalle: !tunel.red ? "" : tunel.red.recibido > 0 ? "Conectado · " + (tunel.red.ip || "sin IPv4") : "Prendido, el servidor no contesta"
                            elegida: (tunel.red?.recibido ?? 0) > 0
                        }
                        NotaCajon { visible: tunel.choca; text: "Lleva a la red en la que ya estás: apágalo si algo de ella no responde." }
                        NotaCajon { visible: panel.con.todoPorAqui(tunel.modelData); text: "Todo tu internet pasa por este túnel." }
                    }
                }
            }
        ]
    }

}
