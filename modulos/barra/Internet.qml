import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Ventanita de internet: arriba como estas conectado; luego lo que se prende (WiFi, hotspot, cable, VPN y modo
// avion, siempre en ese orden) y debajo el detalle de lo que esta prendido. El Bluetooth tiene la suya.
// No sale en lo que se graba o comparte, salvo que se prenda en los ajustes; con el QR, nunca (lleva la contrasena).
Cajon {
    id: panel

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
    property bool verPreparar: false    // como se prepara el hotspot
    readonly property int gente: wifi?.hotspotActivo ? wifi.conectados : 0
    readonly property string cortarGente: gente === 1 ? "¿Desconectar a 1?" : "¿Desconectar a los " + gente + "?"
    readonly property bool porWifi: con.salida?.tipo === "wifi"
    function copiar(texto) { Quickshell.execDetached(["wl-copy", "--", texto]); }

    TarjetaEstado {
        icono: panel.con.iconoRed
        viva: panel.con.salida !== null
        titulo: panel.con.salida ? (panel.porWifi ? panel.wifi?.conectada?.nombre ?? "Conectado por WiFi" : panel.con.salida.tipo === "cable" ? "Conectado por cable" : "Conectado por VPN")
              : panel.con.avion ? "Modo avión" : "Sin internet"
        detalle: panel.con.salida ? panel.con.salida.nombre + (panel.con.salida.ip ? " · " + panel.con.salida.ip : "")
               : panel.con.avionFisico ? "Lo puso la tecla o el interruptor de tu computadora: se quita desde ahí"
               : panel.con.avion ? "El cable sigue funcionando" : "Conecta un cable o entra a una red"
    }

    Cuadricula {
        Baldosa {
            visible: panel.hayTarjeta
            enabled: !panel.con.avion
            icono: "󰖩"
            titulo: "WiFi"
            prendido: panel.enWifi
            detalle: !prendido ? "Apagado" : panel.wifi.conectada?.nombre ?? "Sin conectar"
            ocupado: panel.wifi?.cambiando ?? false
            // Una sola tarjeta: prender el WiFi apaga el hotspot, y al reves.
            confirmar: prendido ? panel.porWifi : panel.gente > 0
            pregunta: prendido ? "¿Cortar tu internet?" : panel.cortarGente
            falla: panel.wifi?.errorHotspot ? "" : panel.wifi?.error ?? ""
            onAlternado: panel.wifi.ponerWifi(!prendido)
        }
        Baldosa {
            visible: panel.hayTarjeta
            enabled: !panel.con.avion
            icono: "󱜠"
            titulo: "Hotspot"
            readonly property bool listo: panel.wifi?.hotspotListo ?? false
            prendido: panel.wifi?.hotspotActivo ?? false
            detalle: !listo ? "Falta prepararlo" : !prendido ? "Apagado" : panel.gente === 0 ? "Nadie conectado" : panel.gente === 1 ? "1 aparato" : panel.gente + " aparatos"
            ayuda: "Comparte tu internet por WiFi"
            ocupado: panel.wifi?.cambiando ?? false
            confirmar: listo && (prendido ? panel.gente > 0 : panel.porWifi)
            pregunta: prendido ? panel.cortarGente : "¿Cortar tu internet?"
            falla: panel.wifi?.errorHotspot ? panel.wifi.error : ""
            onAlternado: if (!listo) panel.verPreparar = !panel.verPreparar; else if (prendido) panel.wifi.apagarHotspot(); else panel.wifi.prenderHotspot()
        }
        Baldosa {
            visible: panel.cables.length > 0
            icono: "󰈀"
            titulo: "Cable"
            prendido: panel.cables.some(i => i.encendida)
            detalle: !prendido ? "Apagado" : panel.cables.some(i => i.arriba) ? "Conectado" : "Sin cable"
            ayuda: panel.cables.length < 2 ? "" : panel.cables.map(i => i.nombre + (i.ip ? " · " + i.ip : "")).join("\n")
            ocupado: panel.con.cambiandoCable
            confirmar: prendido && panel.con.salida?.tipo === "cable"
            pregunta: "¿Cortar tu internet?"
            falla: panel.con.errorCable
            onAlternado: panel.con.ponerCable(!prendido)
        }
        Baldosa {
            visible: panel.con.tailscale !== null
            icono: "󰖂"
            titulo: "Tailscale"
            prendido: panel.enTailscale
            detalle: !prendido ? "VPN apagada" : panel.con.tailscale.ip || "Conectada"
            ocupado: panel.con.cambiandoVpn === "tailscale"
            confirmar: prendido
            pregunta: "¿Cortar la VPN?"
            falla: panel.con.errorVpnDe === "tailscale" ? panel.con.errorVpn : ""
            onAlternado: panel.con.ponerVpn("tailscale", !prendido)
        }
        // ScriptModel: la red se relee cada 10 s y no debe rehacer la baldosa a medio confirmar.
        Repeater {
            model: ScriptModel { values: panel.con.nombresWg }
            Baldosa {
                required property string modelData
                readonly property var red: panel.con.interfaces.find(i => i.nombre === modelData && i.arriba) ?? null
                readonly property bool choca: panel.con.choca(modelData)
                icono: "󰦝"
                titulo: modelData
                prendido: red !== null
                detalle: !red ? "WireGuard" : red.recibido > 0 ? red.ip || "Conectado" : "No contesta"
                ayuda: [red && !(red.recibido > 0) ? "Prendido, pero el servidor no contesta" : "",
                        choca ? "Lleva a la red en la que ya estás: apágalo si algo de ella no responde" : "",
                        panel.con.todoPorAqui(modelData) ? "Todo tu internet pasa por este túnel" : ""].filter(t => t !== "").join("\n")
                ocupado: panel.con.cambiandoVpn === modelData
                confirmar: prendido || choca
                pregunta: prendido ? "¿Cortar la VPN?" : "¿Cortar tu red?"
                falla: panel.con.errorVpnDe === modelData ? panel.con.errorVpn : ""
                onAlternado: panel.con.ponerVpn(modelData, !prendido)
            }
        }
        // Al quitarlo, lo inalambrico vuelve como estaba.
        Baldosa {
            visible: panel.con.hayAntenas
            icono: "󰀝"
            titulo: "Modo avión"
            prendido: panel.con.avion
            ayuda: "Apaga WiFi, hotspot y Bluetooth. El cable sigue funcionando"
            ocupado: panel.con.cambiandoAvion
            confirmar: !prendido && (panel.porWifi || panel.gente > 0)
            pregunta: panel.gente > 0 ? panel.cortarGente : "¿Cortar tu internet?"
            falla: panel.con.errorAvion
            onAlternado: panel.con.ponerAvion(!prendido, panel.wifi?.encendido ? panel.wifi.rutaTarjeta : "")
        }
    }
    Aparece {
        mostrar: panel.verPreparar && !(panel.wifi?.hotspotListo ?? false)
        NotaCajon {
            text: "Prepara el hotspot una vez, en una terminal:\nsudo " + Quickshell.shellPath("modulos/barra/sistema/instalar-hotspot.sh")
        }
    }

    // ---- el QR para que otro telefono o equipo se conecte (WiFi o hotspot), o la contrasena que falta
    Rubro {
        mostrar: (panel.wifi?.qr ?? "") !== "" || (panel.wifi?.faltaClave ?? false)
        titulo: "QR · " + (panel.wifi?.compartiendo ?? "")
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

    // ---- redes WiFi
    Rubro {
        mostrar: panel.enWifi && panel.hayWifi
        titulo: "Redes"
        acciones: [{ texto: panel.wifi?.leyendo ? "Cancelar" : "Leer un QR", hacer: () => panel.wifi.leyendo ? panel.wifi.pararQr() : panel.wifi.leerQr() },
                   { texto: panel.wifi?.buscando ? "Buscando…" : "Buscar", hacer: () => panel.wifi.escanear() }]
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
        // Vivos: al releer la lista no se rehace lo que sigue igual (se perdia la contrasena a medio escribir).
        Vivos { valores: panel.redes.filter(r => r.conectada); clave: r => r.ruta; fila: cRed }
        // Sin conexion, las redes son lo que se viene a buscar.
        Vivos { valores: panel.wifi?.conectada ? [] : panel.otras; clave: r => r.ruta; fila: cRed }
        Rubro {
            mostrar: (panel.wifi?.conectada ?? null) !== null && cuenta > 0
            titulo: "Otras redes"
            recogido: true
            cuenta: panel.otras.length || -1
            Vivos { valores: panel.wifi?.conectada ? panel.otras : []; clave: r => r.ruta; fila: cRed }
        }
    }

    // ---- hotspot
    Rubro {
        mostrar: panel.wifi?.hotspotActivo ?? false
        titulo: "Hotspot"
        acciones: [{ texto: "Ver QR", hacer: () => panel.wifi.compartirHotspot() }]
        NotaCajon { text: "Nombre"; tono: Tema.panel.contenido }
        CampoCajon { id: nombreHotspot; secreto: false; texto: panel.wifi?.hotspotNombre ?? ""; pista: "Nombre del hotspot" }
        NotaCajon { text: "Contraseña"; tono: Tema.panel.contenido }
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

    // ---- VPN: los equipos de Tailscale (los desconectados, al pedirlos) y los tuneles de WireGuard
    Rubro {
        readonly property int lejos: panel.pares.filter(p => !p.en_linea).length
        mostrar: panel.enTailscale
        titulo: "Equipos en Tailscale"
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
    Rubro {
        mostrar: panel.con.hayWg
        titulo: "Túneles WireGuard"
        ayuda: "Elige el archivo .conf que te dio tu servidor"
        acciones: panel.con.agregandoTunel ? [] : [{ texto: "Agregar VPN", hacer: () => { panel.con.agregarTunel(); panel.cerrar(); } }]
        Vivos {
            clave: t => t.nombre
            valores: panel.con.tuneles
            Renglon {
                required property var modelData
                pulsable: false
                icono: "󰦝"
                texto: modelData.nombre
                accesorios: BotonFila { icono: "󰆴"; texto: "Quitar este túnel"; onPulsado: panel.con.quitarTunel(modelData.nombre) }
            }
        }
    }
}
