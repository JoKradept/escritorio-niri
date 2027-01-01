import QtQuick
import Quickshell
import Quickshell.Io

// WiFi con iwd (por D-Bus con busctl; conectar con contrasena va por iwctl, que trae su agente).
// Las contrasenas se guardan en el llavero (secret-tool) al conectarse desde aqui: iwd guarda las
// suyas en /var/lib/iwd, que solo root puede leer, y hacen falta para compartir la red por QR.
// Con NetworkManager (`nm`) se lee con nm.py y se manda con nmcli; lo demas es igual.
Scope {
    id: wifi
    property bool nm: false
    onNmChanged: releer()

    property string estacion: ""        // ruta D-Bus de la estacion (wlan0)
    property string dispositivo: ""     // nombre: wlan0
    property string estado: ""          // connected, disconnected, connecting...
    property bool buscando: false
    property var redes: []              // {ruta, nombre, tipo, conectada, conocida, rutaConocida, senal 0..4}
    readonly property var conectada: redes.find(r => r.conectada) ?? null
    property string error: ""
    property bool errorHotspot: false   // de cual de los dos es
    onErrorChanged: if (error !== "") olvida.restart(); else errorHotspot = false
    Timer { id: olvida; interval: 10000; onTriggered: wifi.error = "" }
    property string qr: ""              // archivo PNG del QR para compartir ("" = no hay)
    property bool leyendo: false        // la camara esta abierta buscando un QR
    property bool abierta: false        // la ventanita esta abierta: se lee mas seguido

    // ---- hotspot (iwd en modo punto de acceso; networkd reparte direcciones y comparte la salida)
    property string modoTarjeta: ""     // "station" o "ap"
    property bool hotspotActivo: false
    property bool encendido: true       // la tarjeta
    property string rutaTarjeta: ""
    property bool hotspotListo: false   // existe /etc/systemd/network/10-hotspot.network
    property string hotspotNombre: ""
    property string hotspotClave: ""
    property int conectados: 0
    property bool cambiando: false

    // ---- leer
    function leer(texto) {
        let d;
        try { d = JSON.parse(texto).data[0]; } catch (e) { return; }
        const v = (obj, i, k) => obj[i]?.[k]?.data;
        let est = "", disp = "", modo = "", ap = false, tarjeta = "", prendida = false;
        const conocidas = {};
        for (const [ruta, i] of Object.entries(d)) {
            // La tarjeta: su Device siempre esta; Station solo en modo normal, AccessPoint en hotspot.
            if (i["net.connman.iwd.Device"] && i["net.connman.iwd.Device"].Mode && !disp) {
                disp = v(i, "net.connman.iwd.Device", "Name") ?? "";
                modo = v(i, "net.connman.iwd.Device", "Mode") ?? "";
                tarjeta = ruta;
                prendida = v(i, "net.connman.iwd.Device", "Powered") !== false;
                if (i["net.connman.iwd.Station"]) {
                    est = ruta;
                    estado = v(i, "net.connman.iwd.Station", "State") ?? "";
                    buscando = v(i, "net.connman.iwd.Station", "Scanning") ?? false;
                }
                if (i["net.connman.iwd.AccessPoint"]) {
                    ap = v(i, "net.connman.iwd.AccessPoint", "Started") === true;
                    hotspotNombre = v(i, "net.connman.iwd.AccessPoint", "Name") ?? hotspotNombre;
                }
            }
            if (i["net.connman.iwd.KnownNetwork"]) conocidas[ruta] = true;
        }
        estacion = est;
        dispositivo = disp;
        rutaTarjeta = tarjeta;
        encendido = prendida;
        modoTarjeta = modo;
        hotspotActivo = ap;
        if (!est) { redes = []; if (ap) clientes.running = true; return; }
        const lista = [];
        for (const [ruta, i] of Object.entries(d)) {
            const n = i["net.connman.iwd.Network"];
            if (!n) continue;
            const kn = n.KnownNetwork?.data ?? "";
            lista.push({ ruta: ruta, nombre: n.Name.data, tipo: n.Type.data, conectada: n.Connected.data === true,
                         conocida: kn !== "" && conocidas[kn] === true, rutaConocida: kn, senal: -1 });
        }
        redes = lista;
        if (est) orden.running = true;
    }
    function ordenar(texto) {
        let d;
        try { d = JSON.parse(texto).data[0]; } catch (e) { return; }
        const fuerza = new Map(d.map(([ruta, dbm]) => [ruta, dbm / 100]));    // centesimas de dBm
        const barras = dbm => dbm >= -55 ? 4 : dbm >= -65 ? 3 : dbm >= -75 ? 2 : dbm >= -85 ? 1 : 0;
        redes = redes.filter(r => fuerza.has(r.ruta) || r.conectada)
                     .map(r => Object.assign({}, r, { senal: fuerza.has(r.ruta) ? barras(fuerza.get(r.ruta)) : 0 }))
                     .sort((a, b) => (b.conectada - a.conectada) || (fuerza.get(b.ruta) ?? -999) - (fuerza.get(a.ruta) ?? -999));
    }
    function leerNm(texto) {
        let d;
        try { d = JSON.parse(texto); } catch (e) { return; }
        dispositivo = d.dispositivo;
        rutaTarjeta = d.dispositivo;
        encendido = d.encendido;
        estado = d.estado;
        hotspotActivo = d.hotspot;
        modoTarjeta = d.hotspot ? "ap" : "station";
        estacion = d.hotspot ? "" : d.dispositivo;
        redes = d.redes.map(r => Object.assign(r, { ruta: r.nombre, rutaConocida: r.conocida, conocida: r.conocida !== "" }));
        if (d.hotspot) { hotspotNombre = d.hotspotNombre || hotspotNombre; clientes.running = true; }
    }
    Process {
        id: lectorNm
        command: ["python3", Qt.resolvedUrl("nm.py").toString().replace("file://", "")]
        stdout: StdioCollector { onStreamFinished: wifi.leerNm(text) }
    }
    Process {
        id: objetos
        command: ["busctl", "--system", "--json=short", "call", "net.connman.iwd", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"]
        stdout: StdioCollector { onStreamFinished: wifi.leer(text) }
    }
    Process {
        id: orden
        command: ["busctl", "--system", "--json=short", "call", "net.connman.iwd", wifi.estacion, "net.connman.iwd.Station", "GetOrderedNetworks"]
        stdout: StdioCollector { onStreamFinished: wifi.ordenar(text) }
    }
    function releer() {
        if (nm) { hotspotListo = true; if (!lectorNm.running) lectorNm.running = true; return; }      // comparte la salida el solo
        if (!objetos.running) objetos.running = true; if (!listo.running) listo.running = true;
    }
    Process {
        id: listo
        command: ["test", "-f", "/etc/systemd/network/10-hotspot.network"]
        onExited: codigo => wifi.hotspotListo = codigo === 0
    }
    Process {
        id: clientes
        command: ["ip", "-j", "neigh", "show", "dev", wifi.dispositivo || "wlan0"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { wifi.conectados = JSON.parse(text).filter(n => n.state && !n.state.includes("FAILED") && !n.state.includes("INCOMPLETE")).length; }
                catch (e) { wifi.conectados = 0; }
            }
        }
    }

    // Nombre y contrasena del hotspot: en el llavero; la primera vez se inventan.
    function prepararHotspot() {
        buscarHotspot.running = true;
    }
    Process {
        id: buscarHotspot
        command: ["secret-tool", "lookup", "escritorio", "hotspot"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null;
                try { d = JSON.parse(text); } catch (e) {}
                if (d && d.nombre && d.clave) { wifi.hotspotNombre = d.nombre; wifi.hotspotClave = d.clave; return; }
                const letras = "abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789";
                let c = "";
                for (let i = 0; i < 12; i++) c += letras[Math.floor(Math.random() * letras.length)];
                wifi.guardarHotspot("Hotspot de " + (Quickshell.env("USER") || "Arch"), c);
            }
        }
    }
    function guardarHotspot(nombre, clave) {
        hotspotNombre = nombre;
        hotspotClave = clave;
        guardar.texto = JSON.stringify({ nombre: nombre, clave: clave });
        guardar.command = ["secret-tool", "store", "--label=Hotspot de la barra", "escritorio", "hotspot"];
        guardar.running = true;
    }
    function prenderHotspot() {
        if (!hotspotNombre || hotspotClave.length < 8) { errorHotspot = true; error = "La contraseña del hotspot necesita al menos 8 letras."; return; }
        error = ""; cambiando = true;
        errorHotspot = true;
        modoAp.command = nm ? ["sh", "-c", 'nmcli radio wifi on; exec nmcli device wifi hotspot ifname "$1" con-name escritorio-hotspot ssid "$2" password "$3"', "sh", dispositivo, hotspotNombre, hotspotClave]
                       : ["sh", "-c", 'iwctl device "$1" set-property Powered on; iwctl device "$1" set-property Mode ap && sleep 1 && { iwctl ap "$1" stop >/dev/null 2>&1; true; } && iwctl ap "$1" start "$2" "$3"',
                          "sh", dispositivo || "wlan0", hotspotNombre, hotspotClave];
        modoAp.running = true;
    }
    // Con el hotspot prendido, prender el WiFi es regresar la tarjeta a su modo normal.
    function ponerWifi(si) {
        if (si && hotspotActivo) { apagarHotspot(); return; }
        error = ""; cambiando = true;
        errorHotspot = false;
        modoAp.command = nm ? ["nmcli", "radio", "wifi", si ? "on" : "off"] : ["busctl", "--system", "set-property", "net.connman.iwd", rutaTarjeta, "net.connman.iwd.Device", "Powered", "b", String(si)];
        modoAp.running = true;
    }
    function apagarHotspot() {
        error = ""; cambiando = true;
        errorHotspot = true;
        // NetworkManager no regresa solo a la red de antes si se le pidio el hotspot a mano: se le pide.
        modoAp.command = nm ? ["sh", "-c", 'nmcli device disconnect "$1" && { nmcli device connect "$1" >/dev/null 2>&1; true; }', "sh", dispositivo]
                       : ["sh", "-c", 'iwctl ap "$1" stop; iwctl device "$1" set-property Mode station', "sh", dispositivo || "wlan0"];
        modoAp.running = true;
    }
    Process {
        id: modoAp
        stderr: StdioCollector { id: errAp }
        stdout: StdioCollector { id: outAp }
        onExited: codigo => {
            wifi.cambiando = false;
            if (codigo !== 0) wifi.error = "No se pudo: " + ((errAp.text + outAp.text).replace(/\x1b\[[0-9;]*m/g, "").trim() || "no se pudo");
            wifi.releer();
        }
    }
    function compartirHotspot() {
        compartiendo = hotspotNombre;
        qr = "";
        hacerQrCon(hotspotNombre, hotspotClave, "WPA");
    }
    // Solo con la ventanita abierta: cerrada nadie mira la lista.
    Timer { running: wifi.abierta; repeat: true; triggeredOnStart: true; interval: 3000; onTriggered: wifi.releer() }
    Component.onCompleted: { prepararHotspot(); releer(); }

    // ---- acciones
    function mandarNm(...que) { Quickshell.execDetached(["nmcli", ...que]); despues.restart(); }
    function llamar(ruta, interfaz, metodo) {
        Quickshell.execDetached(["busctl", "--system", "call", "net.connman.iwd", ruta, interfaz, metodo]);
        despues.restart();
    }
    Timer { id: despues; interval: 1500; onTriggered: wifi.releer() }
    function escanear() { if (nm) mandarNm("device", "wifi", "rescan"); else if (estacion) llamar(estacion, "net.connman.iwd.Station", "Scan"); }
    function desconectar() { if (nm) mandarNm("device", "disconnect", dispositivo); else if (estacion) llamar(estacion, "net.connman.iwd.Station", "Disconnect"); }
    function olvidar(red) {
        if (red.rutaConocida && nm) mandarNm("connection", "delete", "uuid", red.rutaConocida);
        else if (red.rutaConocida) llamar(red.rutaConocida, "net.connman.iwd.KnownNetwork", "Forget");
        Quickshell.execDetached(["secret-tool", "clear", "escritorio", "wifi", "ssid", red.nombre]);
    }
    // Sin contrasena: abiertas o ya conocidas (iwd la tiene). Con contrasena: iwctl y al llavero.
    function conectar(nombre, clave) {
        error = ""; errorHotspot = false;
        const red = redes.find(r => r.nombre === nombre);
        if (!clave) {
            if (nm) {
                conexion.clave = "";
                conexion.nombre = nombre;
                conexion.command = red?.conocida ? ["nmcli", "connection", "up", "uuid", red.rutaConocida, "ifname", dispositivo] : ["nmcli", "device", "wifi", "connect", nombre, "ifname", dispositivo];
                conexion.running = true;
            } else if (red) llamar(red.ruta, "net.connman.iwd.Network", "Connect");
            return;
        }
        conexion.nombre = nombre;
        conexion.clave = clave;
        conexion.command = nm ? ["nmcli", "device", "wifi", "connect", nombre, "password", clave, "ifname", dispositivo] : ["iwctl", "--passphrase", clave, "station", dispositivo || "wlan0", "connect", nombre];
        conexion.running = true;
    }
    Process {
        id: conexion
        property string nombre: ""
        property string clave: ""
        stderr: StdioCollector { id: errConexion }
        stdout: StdioCollector { id: outConexion }
        onExited: codigo => {
            if (codigo === 0) { if (clave !== "") wifi.guardarClave(nombre, clave); }
            else wifi.error = "No se pudo conectar a " + nombre + ": " + ((errConexion.text + outConexion.text).replace(/\x1b\[[0-9;]*m/g, "").trim() || "contraseña incorrecta o red fuera de alcance");
            clave = "";
            wifi.releer();
        }
    }
    function guardarClave(nombre, clave) {
        guardar.texto = clave;
        guardar.command = ["secret-tool", "store", "--label=WiFi " + nombre, "escritorio", "wifi", "ssid", nombre];
        guardar.running = true;
    }
    Process {
        id: guardar
        property string texto: ""
        stdinEnabled: true
        onStarted: { write(texto); stdinEnabled = false; }
        onExited: { texto = ""; stdinEnabled = true; }
    }

    // ---- QR: leer con la camara (zbarcam) y compartir (qrencode)
    // Formato WIFI:T:WPA;S:nombre;P:clave;; con \ ; , : " escapados con \.
    function escapar(s) { return s.replace(/([\\;,:"])/g, "\\$1"); }
    function campos(qr) {
        const r = {};
        let k = "", v = "", enValor = false;
        const cuerpo = qr.replace(/^WIFI:/i, "");
        for (let i = 0; i < cuerpo.length; i++) {
            const c = cuerpo[i];
            if (c === "\\" && i + 1 < cuerpo.length) { (enValor ? (v += cuerpo[++i]) : (k += cuerpo[++i])); continue; }
            if (!enValor && c === ":") { enValor = true; continue; }
            if (c === ";") { if (k) r[k.toUpperCase()] = v; k = ""; v = ""; enValor = false; continue; }
            if (enValor) v += c; else k += c;
        }
        return r;
    }
    function leerQr() { error = ""; leyendo = true; camara.running = true; }
    function pararQr() { camara.running = false; leyendo = false; }
    Process {
        id: camara
        command: ["zbarcam", "--raw", "--oneshot", "-Sdisable", "-Sqrcode.enable", "--prescale=640x480"]
        stdout: StdioCollector {
            onStreamFinished: {
                wifi.leyendo = false;
                const t = text.trim();
                if (!t) return;
                if (!/^WIFI:/i.test(t)) { wifi.error = "Ese QR no es de una red WiFi."; return; }
                const c = wifi.campos(t);
                if (!c.S) { wifi.error = "El QR no trae el nombre de la red."; return; }
                wifi.conectar(c.S, c.T && c.T.toLowerCase() !== "nopass" ? (c.P ?? "") : "");
            }
        }
        onExited: wifi.leyendo = false
    }

    // Compartir: la contrasena sale del llavero; si no esta, Internet la pide (`clave`).
    property string compartiendo: ""     // nombre de la red cuyo QR se esta mostrando o pidiendo
    property bool faltaClave: false
    function compartir(nombre) {
        error = ""; qr = ""; faltaClave = false;
        compartiendo = nombre;
        const red = redes.find(r => r.nombre === nombre);
        if (red && red.tipo === "open") { hacerQr(nombre, ""); return; }
        buscarClave.command = ["secret-tool", "lookup", "escritorio", "wifi", "ssid", nombre];
        buscarClave.running = true;
    }
    Process {
        id: buscarClave
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") wifi.hacerQr(wifi.compartiendo, text);
                else wifi.faltaClave = true;
            }
        }
    }
    function compartirCon(clave) { faltaClave = false; guardarClave(compartiendo, clave); hacerQr(compartiendo, clave); }
    function hacerQr(nombre, clave) {
        const red = redes.find(r => r.nombre === nombre);
        hacerQrCon(nombre, clave, !red || red.tipo === "psk" ? "WPA" : red.tipo === "open" ? "nopass" : "WPA");
    }
    function hacerQrCon(nombre, clave, tipo) {
        const texto = "WIFI:T:" + tipo + ";S:" + escapar(nombre) + ";" + (clave ? "P:" + escapar(clave) + ";" : "") + ";";
        const archivo = Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-wifi-qr.png";
        crearQr.archivo = archivo;
        crearQr.command = ["qrencode", "-o", archivo, "-s", "8", "-m", "2", "--foreground=1b1b24", "--background=ffffff", texto];
        crearQr.running = true;
    }
    Process {
        id: crearQr
        property string archivo: ""
        onExited: codigo => { wifi.qr = codigo === 0 ? "file://" + archivo + "?" + Date.now() : ""; if (codigo !== 0) wifi.error = "No se pudo hacer el QR."; }
    }
    function cerrarQr() {
        qr = ""; compartiendo = ""; faltaClave = false;
        Quickshell.execDetached(["rm", "-f", Quickshell.env("XDG_RUNTIME_DIR") + "/escritorio-wifi-qr.png"]);
    }
}
