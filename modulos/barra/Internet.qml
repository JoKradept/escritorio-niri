import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Ventanita de internet: el cable, el WiFi con sus redes, el hotspot, las VPN y el modo avion. Lo prendido se
// despliega; lo que casi no se usa empieza plegado. El Bluetooth tiene la suya.
// No sale en lo que se graba o comparte, salvo que se prenda en los ajustes; con el QR, nunca (lleva la contrasena).
Cajon {
    id: panel
    seccion: "red"

    signal cerrar
    property var con
    property var wifi: null
    readonly property bool hayWifi: wifi !== null && wifi.estacion !== ""
    readonly property bool hayTarjeta: wifi !== null && wifi.dispositivo !== ""
    readonly property bool enWifi: hayTarjeta && !con.avion && wifi.encendido && !wifi.hotspotActivo
    readonly property var redes: (wifi?.redes ?? []).slice(0, 14)
    readonly property var otras: redes.filter(r => !r.conectada)
    property string pidiendo: ""        // red a la que se quiere entrar (pide contrasena)
    readonly property var cables: con.interfaces.filter(i => i.tipo === "cable")
    readonly property bool enTailscale: con.tailscale?.estado === "Running"
    readonly property var pares: enTailscale ? con.tailscale.pares : []
    property bool todosLosPares: false  // tambien los desconectados
    readonly property int gente: wifi?.hotspotActivo ? wifi.conectados : 0
    readonly property string cortarGente: gente === 1 ? "¿Desconectar a 1?" : "¿Desconectar a los " + gente + "?"
    readonly property bool porWifi: con.salida?.tipo === "wifi"
    function copiar(texto) { Quickshell.execDetached(["wl-copy", "--", texto]); }

    Rubro {
        mostrar: panel.cables.length > 0
        titulo: "Cable"
        interruptor: true
        prendido: panel.cables.some(i => i.encendida)
        ocupado: panel.con.cambiandoCable
        confirmar: prendido && panel.con.salida?.tipo === "cable"
        pregunta: "¿Cortar tu internet?"
        falla: panel.con.errorCable
        onAlternado: panel.con.ponerCable(!prendido)
        Vivos {
            clave: i => i.nombre
            valores: panel.cables
            Renglon {
                required property var modelData
                pulsable: false
                icono: "󰈀"
                texto: modelData.nombre
                detalle: modelData.nombre === panel.con.principal ? "Conectado · " + modelData.ip
                       : !modelData.encendida ? "Apagado"
                       : modelData.arriba ? "Encendido · " + (modelData.ip || "sin dirección") : "Sin cable conectado"
                elegida: modelData.nombre === panel.con.principal
            }
        }
    }

    // ---- el QR para que otro telefono o equipo se conecte (WiFi o hotspot), o la contrasena que falta
    Rubro {
        mostrar: (panel.wifi?.qr ?? "") !== "" || (panel.wifi?.faltaClave ?? false)
        titulo: "QR · " + (panel.wifi?.compartiendo ?? "")
        plegable: false
        acciones: [{ texto: "Ocultar", hacer: () => panel.wifi.cerrarQr() }]
        // La contrasena no estaba en el llavero (la red se guardo fuera de la barra).
        Aparece {
            mostrar: panel.wifi?.faltaClave ?? false
            NotaCajon {
                text: "Escribe la contraseña de " + (panel.wifi?.compartiendo ?? "") + " una vez: se guarda en tu llavero para las próximas."
            }
        }
        Aparece {
            mostrar: panel.wifi?.faltaClave ?? false
            RowLayout {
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
        }
        Aparece {
            mostrar: (panel.wifi?.qr ?? "") !== ""
            Image {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 200
                Layout.preferredHeight: 200
                source: panel.wifi?.qr ?? ""
                fillMode: Image.PreserveAspectFit
                smooth: false
                cache: false
            }
        }
        Aparece { mostrar: (panel.wifi?.qr ?? "") !== ""; NotaCajon { horizontalAlignment: Text.AlignHCenter; text: "Escanéalo con la cámara del teléfono" } }
    }

    // ---- WiFi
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
            Aparece {
                mostrar: red.pide
                RowLayout {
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
    }
    Rubro {
        mostrar: panel.hayTarjeta
        enabled: !panel.con.avion
        titulo: "WiFi"
        interruptor: true
        prendido: panel.enWifi
        ocupado: panel.wifi?.cambiando ?? false
        // Una sola tarjeta: prender el WiFi apaga el hotspot, y al reves.
        confirmar: prendido ? panel.porWifi : panel.gente > 0
        pregunta: prendido ? "¿Cortar tu internet?" : panel.cortarGente
        falla: panel.wifi?.errorHotspot ? "" : panel.wifi?.error ?? ""
        onAlternado: panel.wifi.ponerWifi(!prendido)
        Aparece {
            mostrar: panel.wifi?.leyendo ?? false
            Renglon {
                icono: "󰄀"
                texto: "Leyendo QR…"
                detalle: "Apunta la cámara al QR de la red"
                elegida: true
                tono: Tema.amarillo
                onPulsada: panel.wifi.pararQr()
            }
        }
        // Vivos: al releer la lista no se rehace lo que sigue igual (se perdia la contrasena a medio escribir).
        Vivos { valores: panel.redes.filter(r => r.conectada); clave: r => r.ruta; fila: cRed }
        // Sin conexion, las redes son lo que se viene a buscar.
        Vivos { valores: panel.wifi?.conectada ? [] : panel.otras; clave: r => r.ruta; fila: cRed }
        Rubro {
            mostrar: (panel.wifi?.conectada ?? null) !== null && cuenta > 0
            anidado: true
            titulo: "Otras redes"
            recogido: true
            cuenta: panel.otras.length || -1
            Vivos { valores: panel.wifi?.conectada ? panel.otras : []; clave: r => r.ruta; fila: cRed }
        }
        RowLayout {
            visible: panel.hayWifi
            Layout.fillWidth: true
            spacing: 4
            BotonCajon { Layout.fillWidth: true; texto: panel.wifi?.buscando ? "Buscando…" : "Buscar redes"; onPulsado: panel.wifi.escanear() }
            BotonCajon { Layout.fillWidth: true; texto: panel.wifi?.leyendo ? "Cancelar" : "Leer un QR"; onPulsado: panel.wifi.leyendo ? panel.wifi.pararQr() : panel.wifi.leerQr() }
        }
    }

    // ---- hotspot: compartir el internet (del cable) por WiFi
    Rubro {
        id: hotspot
        readonly property bool listo: panel.wifi?.hotspotListo ?? false
        mostrar: panel.hayTarjeta
        enabled: !panel.con.avion
        titulo: "Hotspot"
        recogido: true                      // sin preparar: el encabezado dice como se prepara
        interruptor: listo
        prendido: panel.wifi?.hotspotActivo ?? false
        ocupado: panel.wifi?.cambiando ?? false
        confirmar: prendido ? panel.gente > 0 : panel.porWifi
        pregunta: prendido ? panel.cortarGente : "¿Cortar tu internet?"
        falla: panel.wifi?.errorHotspot ? panel.wifi.error : ""
        acciones: listo ? [{ texto: "Ver QR", hacer: () => panel.wifi.compartirHotspot() }] : []
        onAlternado: if (prendido) panel.wifi.apagarHotspot(); else panel.wifi.prenderHotspot()
        NotaCajon {
            text: !hotspot.listo ? "Comparte tu internet por WiFi. Prepáralo una vez, en una terminal:\nsudo " + Quickshell.shellPath("modulos/barra/sistema/instalar-hotspot.sh")
                : panel.gente === 0 ? "Nadie conectado." : panel.gente === 1 ? "1 aparato conectado." : panel.gente + " aparatos conectados."
        }
        Rubro {
            mostrar: hotspot.listo
            anidado: true
            titulo: "Nombre y contraseña"
            recogido: true
            CampoCajon { id: nombreHotspot; secreto: false; texto: panel.wifi?.hotspotNombre ?? ""; pista: "Nombre del hotspot" }
            CampoCajon { id: claveHotspot; texto: panel.wifi?.hotspotClave ?? ""; pista: "8 o más letras" }
            // Los cambios piden volver a levantarlo.
            Aparece {
                mostrar: nombreHotspot.texto !== panel.wifi?.hotspotNombre || claveHotspot.texto !== panel.wifi?.hotspotClave
                BotonCajon {
                    enabled: nombreHotspot.texto !== "" && claveHotspot.texto.length >= 8
                    Layout.fillWidth: true
                    texto: claveHotspot.texto.length < 8 ? "La contraseña necesita 8 letras" : "Guardar y reiniciar el hotspot"
                    onPulsado: { if (!enabled) return; panel.wifi.guardarHotspot(nombreHotspot.texto, claveHotspot.texto); panel.wifi.prenderHotspot(); }
                }
            }
        }
    }

    // ---- VPN: Tailscale con sus equipos (los desconectados, al pedirlos) y los tuneles de WireGuard
    Rubro {
        mostrar: panel.con.tailscale !== null || panel.con.hayWg || panel.con.nombresWg.length > 0
        titulo: "VPN"
        Aparece {
            mostrar: panel.con.tailscale !== null
            Renglon {
                icono: "󰖂"
                texto: "Tailscale"
                detalle: !elegida ? "Apagado" : panel.con.tailscale.ip || "Conectado"
                interruptor: true
                elegida: panel.enTailscale
                ocupado: panel.con.cambiandoVpn === "tailscale"
                confirmar: elegida
                pregunta: "¿Cortar la VPN?"
                falla: panel.con.errorVpnDe === "tailscale" ? panel.con.errorVpn : ""
                onPulsada: panel.con.ponerVpn("tailscale", !elegida)
            }
        }
        Rubro {
            readonly property int lejos: panel.pares.filter(p => !p.en_linea).length
            mostrar: panel.enTailscale
            anidado: true
            titulo: "Equipos"
            recogido: true
            cuenta: panel.pares.length - lejos
            acciones: lejos > 0 ? [{ texto: panel.todosLosPares ? "Ver menos" : "Ver todos", hacer: () => panel.todosLosPares = !panel.todosLosPares }] : []
            Vivos {
                clave: p => (p.yo ? "yo " : "") + p.nombre + p.ip
                valores: [{ nombre: "Esta computadora", ip: panel.con.tailscale?.ip ?? "", en_linea: true, yo: true }]
                    .concat(panel.pares.filter(p => p.en_linea || panel.todosLosPares))
                Renglon {
                    required property var modelData
                    pulsable: false
                    enabled: modelData.en_linea
                    icono: modelData.yo ? "󰌢" : modelData.en_linea ? "󰍹" : "󰶐"
                    texto: modelData.nombre
                    detalle: modelData.en_linea ? modelData.ip : "Desconectado"
                    elegida: modelData.yo ?? false
                    accesorios: BotonFila { visible: modelData.ip !== ""; icono: "󰆏"; texto: "Copiar su dirección"; onPulsado: panel.copiar(modelData.ip) }
                }
            }
        }
        Vivos {
            valores: panel.con.nombresWg
            Renglon {
                required property var modelData
                readonly property var red: panel.con.interfaces.find(i => i.nombre === modelData && i.arriba) ?? null
                readonly property bool choca: panel.con.choca(modelData)
                icono: "󰦝"
                texto: modelData
                detalle: !red ? "WireGuard · apagado" : red.recibido > 0 ? red.ip || "Conectado" : "No contesta"
                ayuda: [red && !(red.recibido > 0) ? "Prendido, pero el servidor no contesta" : "",
                        choca ? "Lleva a la red en la que ya estás: apágalo si algo de ella no responde" : "",
                        panel.con.todoPorAqui(modelData) ? "Todo tu internet pasa por este túnel" : ""].filter(t => t !== "").join("\n")
                interruptor: true
                elegida: red !== null
                ocupado: panel.con.cambiandoVpn === modelData
                confirmar: elegida || choca
                pregunta: elegida ? "¿Cortar la VPN?" : "¿Cortar tu red?"
                falla: panel.con.errorVpnDe === modelData ? panel.con.errorVpn : ""
                onPulsada: panel.con.ponerVpn(modelData, !elegida)
                accesorios: BotonFila {
                    visible: panel.con.tuneles.some(t => t.nombre === modelData)
                    icono: "󰆴"; texto: "Quitar este túnel"
                    onPulsado: panel.con.quitarTunel(modelData)
                }
            }
        }
        Aparece {
            mostrar: panel.con.hayWg && !panel.con.agregandoTunel
            BotonCajon { Layout.fillWidth: true; texto: "Agregar un túnel WireGuard"; onPulsado: { panel.con.agregarTunel(); panel.cerrar(); } }
        }
    }

    // ---- al quitarlo, lo inalambrico vuelve como estaba
    Aparece {
        mostrar: panel.con.hayAntenas
        Renglon {
            icono: "󰀝"
            texto: "Modo avión"
            detalle: panel.con.avionFisico ? "Se quita con la tecla de tu computadora" : elegida ? "El cable sigue funcionando" : "Apaga WiFi, hotspot y Bluetooth"
            interruptor: true
            elegida: panel.con.avion
            ocupado: panel.con.cambiandoAvion
            confirmar: !elegida && (panel.porWifi || panel.gente > 0)
            pregunta: panel.gente > 0 ? panel.cortarGente : "¿Cortar tu internet?"
            falla: panel.con.errorAvion
            onPulsada: panel.con.ponerAvion(!elegida, panel.wifi?.encendido ? panel.wifi.rutaTarjeta : "")
        }
    }
}
