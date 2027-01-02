import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.nucleo

// Clic derecho y clic de la rueda en los botones de la barra. Cada boton tiene sus acciones y se eligen en Super+O >
// Barra; aqui esta que hace cada una. Lo que paso se dice unos segundos en el rotulo del boton (aviso).
//   acciones.hacer("audio", "derecho", pantalla, boton)
Scope {
    id: acciones

    property var barra
    property var con                        // Conexiones
    property var wifi
    property var avisos
    property var telefono

    readonly property var nada: ({ v: "nada", t: "Nada" })
    function ajustes(seccion) { return { v: "ajustes", t: "Abrir sus ajustes", hacer: () => Secciones.abrir(seccion) }; }

    // `hacer(pantalla, boton)`; `dice()` se vuelve a leer mientras se ve, asi un error que llega tarde tambien sale.
    readonly property var botones: [
        { clave: "audio", texto: "Audio", derecho: "silenciar", rueda: "ajustes", acciones: [
            { v: "silenciar", t: "Silenciar", hacer: () => callar(barra.salidaAudio), dice: () => barra.salidaAudio?.audio?.muted ? "en silencio" : "con sonido" },
            { v: "siguiente", t: "Cambiar de salida", hacer: () => Pipewire.preferredDefaultAudioSink = otro(aparatos(true), barra.salidaAudio), dice: () => "suena en " + nombre(barra.salidaAudio) },
            { v: "pausa", t: "Pausar o seguir la música", hacer: () => barra.reproductor?.togglePlaying(), dice: () => !barra.reproductor ? "nada que pausar" : barra.reproductor.isPlaying ? "sonando" : "en pausa" },
            { v: "reproductor", t: "Cambiar de reproductor", hacer: () => barra.elegido = otro(barra.reproductores, barra.reproductor)?.dbusName ?? "", dice: () => barra.reproductor?.identity || "ningún reproductor" },
            ajustes("audio"), nada] },
        { clave: "microfono", texto: "Micrófono", derecho: "silenciar", rueda: "ajustes", acciones: [
            { v: "silenciar", t: "Silenciar", hacer: () => callar(barra.microfono), dice: () => barra.microfono?.audio?.muted ? "en silencio" : "te oyen" },
            { v: "siguiente", t: "Cambiar de micrófono", hacer: () => Pipewire.preferredDefaultAudioSource = otro(aparatos(false), barra.microfono), dice: () => "ahora " + nombre(barra.microfono) },
            ajustes("audio"), nada] },
        { clave: "internet", texto: "Internet", derecho: "wifi", rueda: "vpn", acciones: [
            { v: "wifi", t: "Prender o apagar el WiFi", hacer: () => { if (!con.avion && wifi.dispositivo !== "" && !wifi.cambiando) wifi.ponerWifi(!wifi.encendido || wifi.hotspotActivo); },
              dice: () => con.avion ? "primero quita el modo avión" : wifi.dispositivo === "" ? "no hay tarjeta de WiFi" : wifi.error || (wifi.cambiando ? "cambiando el WiFi…" : wifi.encendido ? "WiFi prendido" : "WiFi apagado") },
            { v: "vpn", t: "Prender o apagar la VPN", hacer: () => { if (vpn !== "") con.ponerVpn(vpn, !conVpn); },
              dice: () => vpn === "" ? "no hay ninguna VPN" : con.cambiandoVpn !== "" ? "cambiando " + vpn + "…" : con.errorVpn || vpn + (conVpn ? " conectada" : " apagada") },
            { v: "avion", t: "Modo avión", hacer: () => con.ponerAvion(!con.avion, wifi.encendido ? wifi.rutaTarjeta : ""), dice: () => con.errorAvion || (con.cambiandoAvion ? "cambiando…" : con.avion ? "modo avión" : "sin modo avión") },
            ajustes("red"), nada] },
        { clave: "bluetooth", texto: "Bluetooth", derecho: "ultimo", rueda: "prender", acciones: [
            { v: "ultimo", t: "Conectar o desconectar el último", hacer: (pantalla, boton) => alUltimo(pantalla, boton), dice: () => diceUltimo() },
            { v: "prender", t: "Prender o apagar", hacer: () => { if (barra.bt) barra.bt.enabled = !barra.bt.enabled; }, dice: () => barra.bt?.enabled ? "prendido" : "apagado" },
            { v: "visible", t: "Hacerse visible", hacer: () => { const a = barra.bt; if (!a?.enabled) return; if (!a.discoverable) a.pairable = true; a.discoverable = !a.discoverable; },
              dice: () => !barra.bt?.enabled ? "está apagado" : barra.bt.discoverable ? "te ven como «" + barra.bt.name + "»" : "ya no te ven" },
            ajustes("red"), nada] },
        { clave: "telefono", texto: "Teléfono", derecho: "archivos", rueda: "pantalla", acciones: [
            { v: "archivos", t: "Ver sus archivos", hacer: () => telefono.archivos(), dice: () => diceTel(telefono.abriendo ? "abriendo sus archivos…" : "") },
            { v: "pantalla", t: "Ver su pantalla", hacer: () => telefono.verPantalla(), dice: () => telefono.error || (telefono.viendo ? "abriendo su pantalla…" : "") },
            { v: "enviar", t: "Enviarle un archivo", hacer: p => { p.esconder(); telefono.elegirEnvio(); }, dice: () => diceTel("") },
            { v: "sonar", t: "Hacerlo sonar", hacer: () => { if (telefono.conectado) telefono.pedir("sonar"); }, dice: () => diceTel("está sonando") },
            ajustes("telefono"), nada] },
        { clave: "energia", texto: "Energía", derecho: "modo", rueda: "ajustes", acciones: [
            { v: "modo", t: "Siguiente modo de energía", hacer: () => PowerProfiles.profile = otro(modos, modos.find(m => m.v === PowerProfiles.profile)).v, dice: () => "modo " + (modos.find(m => m.v === PowerProfiles.profile)?.t ?? "") },
            { v: "juego", t: "Modo juego", hacer: () => Juego.alternar(), dice: () => Juego.activo ? "modo juego" : "sin modo juego" },
            ajustes("energia"), nada] },
        { clave: "avisos", texto: "Notificaciones", derecho: "discreto", rueda: "nomolestar", acciones: [
            { v: "discreto", t: "Discreto o normal", hacer: () => avisos.ponerModo(avisos.modo === "discreto" ? "normal" : "discreto"), dice: () => diceModo() },
            { v: "nomolestar", t: "No molestar", hacer: () => avisos.ponerModo(avisos.modo === "nomolestar" ? avisos.previo : "nomolestar"), dice: () => diceModo() },
            ajustes("notificaciones"), nada] },
        { clave: "canasta", texto: "Canasta", derecho: "foto-seccion", rueda: "video-seccion", acciones: [
            { v: "foto-seccion", t: "Capturar una sección", hacer: p => captura(p, "tomar", "seccion") },
            { v: "foto-pantalla", t: "Capturar esta pantalla", hacer: p => captura(p, "tomar", "pantalla:" + p.nombre) },
            { v: "foto-ventana", t: "Capturar una ventana", hacer: p => captura(p, "tomar", "ventana") },
            { v: "video-seccion", t: "Grabar una sección, o detener", hacer: p => captura(p, "alternar") },
            { v: "video-pantalla", t: "Grabar esta pantalla, o detener", hacer: p => captura(p, ...(Paneles.grabando ? ["detener"] : ["empezar", "pantalla:" + p.nombre])) },
            { v: "portapapeles", t: "Abrir el portapapeles", hacer: p => { p.ir(""); Paneles.llamar("portapapeles", "alternar"); } },
            ajustes("grabar"), nada] },
        { clave: "reloj", texto: "Hora", derecho: "tiempo", rueda: "copiar", acciones: [
            { v: "tiempo", t: "Abrir temporizador y alarmas", hacer: () => Paneles.hora?.ir("tiempo") },
            { v: "hoy", t: "Abrir calendario y clima", hacer: () => Paneles.hora?.ir("hoy") },
            { v: "cinco", t: "Temporizador de 5 minutos, o pausarlo", hacer: () => { const h = Paneles.hora; if (h?.resta > 0) h.pausar(); else h?.empezar(300); }, dice: () => !Paneles.hora ? "" : Paneles.hora.corre ? "corre el temporizador" : "temporizador en pausa" },
            { v: "copiar", t: "Copiar la fecha y la hora", hacer: () => Paneles.hora?.copiar(), dice: () => Paneles.hora ? "fecha y hora copiadas" : "" },
            ajustes("hora"), nada] },
        { clave: "usb", texto: "Memorias USB", derecho: "expulsar", rueda: "abrir", acciones: [
            { v: "expulsar", t: "Expulsar", hacer: (pantalla, boton) => conMemoria(pantalla, boton, m => con.expulsar(m)), dice: () => diceUsb("expulsando…") },
            { v: "abrir", t: "Abrir sus archivos", hacer: (pantalla, boton) => conMemoria(pantalla, boton, abrir), dice: () => diceUsb("abriendo…") },
            ajustes("almacenamiento"), nada] }
    ]

    readonly property var lista: botones.reduce((l, b) => l.concat([{ boton: b, clic: "derecho" }, { boton: b, clic: "rueda" }]), [])      // para los ajustes
    function clave(boton, clic) { return "barra.clic." + boton + "." + clic; }
    function elegida(boton, clic) {
        const b = botones.find(b => b.clave === boton);
        const v = Preferencias.leer(clave(boton, clic), b[clic]);
        return b.acciones.find(a => a.v === v) ?? nada;
    }
    property string deQuien: ""
    property var dicho: null
    function aviso(boton) { return deQuien === boton && dicho ? dicho() : ""; }
    Timer { id: olvida; interval: 5000; onTriggered: if (acciones.con.cambiandoVpn !== "" || acciones.wifi.cambiando || acciones.con.usbOcupada) restart(); else acciones.dicho = null }
    function hacer(boton, clic, pantalla, item) {
        const a = elegida(boton, clic);
        if (!a.hacer) return;
        Sonidos.clic();
        reciente = true; recien.restart();
        a.hacer(pantalla, item);
        deQuien = boton; dicho = a.dice ?? null; olvida.restart();
    }
    property bool reciente: false           // BlueZ tarda un instante en decir que esta conectando
    Timer { id: recien; interval: 1500; onTriggered: acciones.reciente = false }

    function otro(lista, actual) { return lista[(lista.indexOf(actual) + 1) % lista.length] ?? null; }

    // ---- audio
    function callar(n) { if (n?.audio) n.audio.muted = !n.audio.muted; }
    function aparatos(salida) { return Pipewire.nodes.values.filter(n => n.audio !== null && !n.isStream && n.isSink === salida && !/^escritorio-/.test(n.name)).sort((a, b) => a.id - b.id); }
    function nombre(n) { return n?.description || n?.nickname || n?.name || "ningún aparato"; }

    function diceTel(haciendo) { return !telefono.conectado ? "no está conectado" : telefono.error || haciendo; }

    // ---- energia
    readonly property var modos: [{ v: PowerProfile.PowerSaver, t: "ahorro" }, { v: PowerProfile.Balanced, t: "equilibrado" }, { v: PowerProfile.Performance, t: "rendimiento" }]
        .filter(m => m.v !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)

    // ---- avisos
    function diceModo() { return ({ normal: "normal", discreto: "discreto", nomolestar: "no molestar" })[avisos.modo]; }

    // ---- vpn: la ultima que se prendio
    readonly property var vpns: (con.tailscale ? ["tailscale"] : []).concat(con.nombresWg)
    readonly property string vpn: vpns.includes(barra.ultimaVpn) ? barra.ultimaVpn : vpns[0] ?? ""
    readonly property bool conVpn: vpn === "tailscale" ? con.tailscale?.estado === "Running" : con.vpns.some(v => v.nombre === vpn)
    Connections { target: acciones.con; function onPrendioVpn(cual) { acciones.barra.recordar({ ultimaVpn: cual }); } }

    // ---- bluetooth: el ultimo aparato que se conecto
    readonly property var aparatosBt: barra.bt?.devices.values ?? []
    readonly property var ultimo: aparatosBt.find(d => d.address === barra.ultimoBt) ?? aparatosBt.find(d => d.connected) ?? aparatosBt.find(d => d.paired) ?? null
    Instantiator {
        model: acciones.barra.bt?.devices ?? null
        QtObject {
            required property var modelData
            readonly property bool unido: modelData.connected
            onUnidoChanged: if (unido) acciones.barra.recordar({ ultimoBt: modelData.address })
        }
    }
    property bool alPrender: false          // conectarlo en cuanto el Bluetooth este prendido
    Connections {
        target: acciones.barra.bt
        function onEnabledChanged() { if (acciones.alPrender && target.enabled) espera.restart(); }
    }
    Timer { id: espera; interval: 800; onTriggered: { acciones.alPrender = false; acciones.reciente = true; recien.restart(); acciones.ultimo?.connect(); } }
    function alUltimo(pantalla, boton) {
        const a = barra.bt;
        if (!a) return;
        if (!ultimo) { pantalla.alternar("bluetooth", boton); return; }
        if (!a.enabled) { alPrender = true; a.enabled = true; }
        else if (ultimo.connected) ultimo.disconnect();
        else ultimo.connect();
    }
    function diceUltimo() {
        if (!ultimo) return "empareja algo primero";
        const n = ultimo.name || ultimo.address;
        return ultimo.connected ? "conectado: " + n : alPrender || reciente || ultimo.state === BluetoothDeviceState.Connecting ? "un momento: " + n + "…" : "desconectado: " + n;
    }

    // ---- captura: la barra se quita antes, que no salga en la foto
    function captura(pantalla, ...que) { pantalla.esconder(); Paneles.activo = ""; Paneles.llamar("grabar", ...que); }

    // ---- usb: con varias se elige en la ventanita
    property string porAbrir: ""
    function conMemoria(pantalla, boton, que) { if (con.memorias.length === 1) que(con.memorias[0]); else pantalla.alternar("usb", boton); }
    function abrir(memoria) {
        const lista = memoria.particiones.find(p => p.montada);
        if (lista) { con.abrir(lista.montada); return; }
        porAbrir = memoria.ruta;
        con.montar(memoria, memoria.particiones);
    }
    Connections {
        target: acciones.con
        function onMemoriasChanged() {
            const lista = acciones.con.memorias.find(m => m.ruta === acciones.porAbrir)?.particiones.find(p => p.montada);
            if (lista) { acciones.porAbrir = ""; acciones.con.abrir(lista.montada); }
        }
        function onErrorUsbChanged() { if (acciones.con.errorUsb !== "") acciones.porAbrir = ""; }
    }
    function diceUsb(haciendo) { return con.errorUsb || (con.usbOcupada ? haciendo : con.memorias.length > 1 ? "elige cuál" : ""); }
}
