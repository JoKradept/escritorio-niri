import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.nucleo

// Perfil de energía, batería e inactividad.
Scope {
    id: ajustes

    Component.onCompleted: Secciones.registrar("energia", 10, bloque, "sistema", "Energía", "󱐋")
    Component.onDestruction: Secciones.quitar("energia")
    Scope {
        Component.onCompleted: Secciones.registrar("juego", 11, bloqueJuego, "sistema", "Modo juego", "󰊴")
        Component.onDestruction: Secciones.quitar("juego")
    }

    Component {
        id: bloqueJuego
        Bloque {
            Apartado {
                titulo: "Modo juego"
                icono: "󰊴"
                EfectoJuego {
                    clave: "automatico"
                    etiqueta: "Se prende solo"
                    detalle: "Con un juego a pantalla completa. Se apaga al cerrarlo"
                    palabras: "modo juego game mode gaming automatico"
                }
                Subtitulo { property string palabras: "modo juego game mode"; text: "Mientras está prendido" }
                EfectoJuego { clave: "avisos"; etiqueta: "Silenciar notificaciones"; detalle: "Quedan guardadas para después. Las urgentes sí salen"; palabras: "modo juego game no molestar" }
                EfectoJuego { clave: "animaciones"; etiqueta: "Quitar animaciones y triángulos"; detalle: "La barra y los menús dejan de moverse"; palabras: "modo juego game motion rendimiento" }
                EfectoJuego { clave: "desenfoque"; etiqueta: "Quitar desenfoques"; detalle: "Los fondos de los menús se ven nítidos"; palabras: "modo juego game blur borroso" }
                EfectoJuego { clave: "despierto"; etiqueta: "No dormir al jugar"; detalle: "Ni oscurecer, ni bloquear, ni apagar la pantalla"; palabras: "modo juego game suspender inactividad idle" }
                AjusteNota { text: "También se prende a mano desde las notificaciones de la barra." }
            }
        }
    }

    Inactividad { id: inactividad }

    readonly property var perfiles: [
        { v: "power-saver", n: PowerProfile.PowerSaver, t: "Ahorro: más batería" },
        { v: "balanced", n: PowerProfile.Balanced, t: "Equilibrado" },
        { v: "performance", n: PowerProfile.Performance, t: "Rendimiento: más calor" }
    ]
    readonly property string comunes: "inactividad idle reposo minutos "
    // El subtitulo sale al buscar cualquiera de los suyos: si no, no se sabe de cual fuente es cada barra.
    component Fuente: Subtitulo {
        property bool disponible: inactividad.conPila
        property string palabras: ajustes.comunes + inactividad.acciones.map(a => a.t + " " + a.p).join(" ")
    }
    component Espera: Ajuste {
        required property var modelData
        property bool pila: false
        readonly property real minutos: inactividad.minutos(modelData.v, pila)
        property bool disponible: (!pila || inactividad.conPila) && (inactividad.conBloqueo || (modelData.v !== "bloquear" && modelData.v !== "suspender"))
        
        etiqueta: modelData.t
        palabras: ajustes.comunes + (pila ? "bateria " : "cargador ") + modelData.p
        maximo: modelData.maximo
        paso: modelData.paso
        predeterminado: 0
        valor: minutos
        textoValor: minutos === 0 ? "Nunca" : minutos + " min"
        onMovido: v => Preferencias.poner(inactividad.clave(modelData.v, pila), Math.round(v) || undefined)
    }

    Component {
        id: bloque
        Bloque {
            id: b

            // ---- lo que se lee al abrir
            readonly property var pila: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
            readonly property string carpeta: pila ? "/sys/class/power_supply/" + pila.nativePath + "/" : ""
            property var modos: []              // perfiles que da el equipo; vacia sin power-profiles-daemon
            property string suspender: ""       // yes, challenge (pide contrasena), no, na
            property string queja: ""
            property int limite: parseInt(tope.text()) || 0
            property int pedido: limite
            onLimiteChanged: pedido = limite

            Process {
                running: true
                command: ["powerprofilesctl", "list"]
                stdout: StdioCollector { onStreamFinished: b.modos = ajustes.perfiles.filter(p => new RegExp("^[* ]*" + p.v + ":", "m").test(text)) }
            }
            Process {
                running: true
                command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanSuspend"]
                stdout: StdioCollector { onStreamFinished: b.suspender = text.split('"')[1] ?? "" }
            }
            FileView { id: tope; path: b.carpeta && b.carpeta + "charge_control_end_threshold"; blockLoading: true; printErrors: false }
            FileView { id: ciclos; path: b.carpeta && b.carpeta + "cycle_count"; blockLoading: true; printErrors: false }
            Process {
                id: ponPerfil
                onExited: codigo => b.queja = codigo === 0 ? "" : "El sistema no dejó cambiar el modo."
            }
            Process {
                id: ponLimite
                stdinEnabled: true
                command: ["pkexec", "tee", b.carpeta + "charge_control_end_threshold"]
                onStarted: { write(b.pedido + "\n"); stdinEnabled = false; }
                onExited: codigo => {
                    b.queja = codigo === 0 ? "" : codigo === 126 || codigo === 127 ? "El límite no cambió: faltó la contraseña." : "La laptop no aceptó ese límite.";
                    stdinEnabled = true;
                    tope.reload();
                    b.pedido = Qt.binding(() => b.limite);      // si no se pudo, se ve el de verdad
                }
            }

            Apartado {
                titulo: "Energía"
                icono: "󱐋"
                Selector {
                    property bool disponible: b.modos.length > 0
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Modo de energía"
                    palabras: "perfil rendimiento ahorro power profile performance"
                    opciones: b.modos.map(p => ({ valor: p.n, texto: p.t }))
                    valor: PowerProfiles.profile
                    predeterminado: PowerProfile.Balanced
                    onElegido: v => { ponPerfil.command = ["powerprofilesctl", "set", ajustes.perfiles.find(p => p.n === v).v]; ponPerfil.running = true; }
                }
                AjusteDato {
                    property bool disponible: b.pila !== null
                    readonly property var total: UPower.displayDevice
                    etiqueta: "Batería"
                    palabras: "carga battery porcentaje watts"
                    valor: Math.round((total?.percentage ?? 0) * 100) + " % · " + (total?.state === UPowerDeviceState.FullyCharged ? "Cargada" : total?.state === UPowerDeviceState.Charging ? "Cargando" : UPower.onBattery ? "En uso" : "Enchufada, sin cargar")
                        + (Math.abs(total?.changeRate ?? 0) > 0.05 ? " · " + Math.abs(total.changeRate).toFixed(1).replace(".", ",") + " W" : "")
                }
                AjusteDato {
                    property bool disponible: b.pila?.healthSupported ?? false
                    etiqueta: "Salud de la batería"
                    palabras: "desgaste health capacity"
                    valor: Math.round(b.pila?.healthPercentage ?? 0) + " % de cuando era nueva"
                }
                AjusteDato {
                    property bool disponible: parseInt(ciclos.text()) > 0       // muchas laptops no los cuentan y dicen 0
                    etiqueta: "Ciclos de carga"
                    palabras: "bateria cycles"
                    valor: ciclos.text().trim()
                }
                Ajuste {
                    property bool disponible: b.pila !== null
                    
                    etiqueta: "Avisar con batería baja"
                    palabras: "notificacion low battery warning"
                    maximo: 50
                    paso: 5
                    predeterminado: 20
                    valor: inactividad.umbral
                    textoValor: valor === 0 ? "Nunca" : Math.round(valor) + " %"
                    onMovido: v => Preferencias.poner("energia.avisoBateria", Math.round(v) === 20 ? undefined : Math.round(v))
                }
                AjusteInterruptor {
                    property bool disponible: b.pila !== null && inactividad.conBloqueo
                    etiqueta: "Suspender con 5 % de batería"
                    detalle: "Avisa 60 segundos antes y se puede cancelar."
                    palabras: "critica low battery suspend dormir"
                    predeterminado: true
                    activo: inactividad.suspendeBaja
                    onCambiado: v => Preferencias.poner("energia.suspenderBaja", v ? undefined : false)
                }
                Ajuste {
                    property bool disponible: b.limite > 0
                    
                    etiqueta: "Límite de carga"
                    palabras: "bateria charge limit threshold cuidar 80"
                    minimo: 50
                    maximo: 100
                    paso: 5
                    predeterminado: 100
                    valor: b.pedido
                    textoValor: b.pedido + " %"
                    onMovido: v => b.pedido = Math.round(v)
                }
                AjusteBoton {
                    property bool disponible: b.pedido !== b.limite
                    etiqueta: "Guardar el límite de carga"
                    palabras: "bateria charge limit threshold cuidar 80"
                    detalle: "Pide tu contraseña. Algunas laptops lo olvidan al reiniciar."
                    texto: "Guardar"
                    habilitado: !ponLimite.running
                    onPulsado: ponLimite.running = true
                }
                AjusteNota { visible: text !== ""; text: b.queja; alerta: true }
            }
            Apartado {
                parte: true
                titulo: "Inactividad"
                icono: "󰒲"
                AjusteInterruptor {
                    etiqueta: "No dormir"
                    detalle: "Detiene todo lo de abajo hasta que lo quites o reinicies. Cerrar la tapa sí suspende."
                    palabras: "cafeina caffeine despierto awake inhibir presentacion"
                    predeterminado: false
                    activo: inactividad.noDormir
                    onCambiado: v => inactividad.noDormir = v
                }
                AjusteNota { text: "Qué hacer cuando nadie usa el equipo. Un video en reproducción lo detiene." }
                Fuente { text: "Con el cargador" }
                Repeater { model: inactividad.acciones; Espera {} }
                Fuente { text: "Con batería" }
                Repeater { model: inactividad.acciones; Espera { pila: true } }
                AjusteInterruptor {
                    property bool disponible: inactividad.conBloqueo
                    etiqueta: "No suspender si suena música"
                    palabras: "inactividad audio idle"
                    predeterminado: true
                    activo: Preferencias.leer("inactividad.musica", true) !== false
                    onCambiado: v => Preferencias.poner("inactividad.musica", v ? undefined : false)
                }
                AjusteNota { text: "Al grabar o compartir pantalla, no se apagan las pantallas ni se suspende. Al suspender, siempre se bloquea." }
                AjusteNota { visible: b.suspender !== "" && b.suspender !== "yes"; alerta: true; text: b.suspender === "challenge" ? "Ahora mismo suspender pide contraseña. Mientras siga así, el equipo no se suspende solo." : "Este equipo no puede suspenderse." }
            }
        }
    }
}
