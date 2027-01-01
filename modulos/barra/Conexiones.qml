import QtQuick
import Quickshell
import Quickshell.Io

// Red (systemd-networkd: se lee con `ip`), Tailscale y memorias USB (lsblk + udisks).
// Se vuelve a leer cuando el sistema avisa de un cambio, no cada tanto.
Scope {
    id: con

    // ---- red
    property var interfaces: []     // {nombre, tipo: "cable"|"wifi"|"wireguard"|"vpn", arriba, ip}
    property string principal: ""   // interfaz de la ruta por defecto
    property var tailscale: null    // {estado, ip, nombre, pares: [{nombre, en_linea, so, ip}]}
    readonly property var salida: interfaces.find(i => i.nombre === principal) ?? null
    readonly property string iconoRed: !salida ? (avion ? "󰀝" : "󰖪") : salida.tipo === "wifi" ? "󰖩" : "󰈀"
    readonly property bool hayWifi: interfaces.some(i => i.tipo === "wifi")
    property bool nm: false         // la red la lleva NetworkManager; si no, iwd y systemd-networkd
    // Tuneles de WireGuard levantados (Tailscale no cuenta: va aparte). Se reconocen por el tipo que
    // da el kernel, no por el nombre (wg0, casa, trabajo...).
    readonly property var vpns: interfaces.filter(i => i.tipo === "wireguard" && i.arriba)
    readonly property bool vpn: vpns.length > 0

    function tipo(i) {
        const clase = i.linkinfo?.info_kind ?? "";
        if (clase === "wireguard") return "wireguard";
        if (clase === "tun" || clase === "tap" || i.ifname.startsWith("tailscale")) return "vpn";
        return i.ifname.startsWith("wl") ? "wifi" : "cable";
    }
    function leerRed(texto) {
        let d;
        try { d = JSON.parse(texto); } catch (e) { return; }
        nm = d.nm === true;
        principal = (d.ruta[0] ?? {}).dev ?? "";
        interfaces = d.addr.filter(i => i.ifname !== "lo" && !/^(docker|veth|br-|virbr)/.test(i.ifname)).map(i => ({
            nombre: i.ifname,
            tipo: tipo(i),
            encendida: (i.flags ?? []).includes("UP")     // aunque no tenga cable puesto
                       && !(nm && i.operstate === "UP" && !(i.addr_info ?? []).some(a => a.family === "inet")),     // NetworkManager la deja prendida y sin direccion
            // WireGuard no tiene "UP" (operstate UNKNOWN): cuenta si tiene direccion.
            arriba: i.operstate === "UP" || (i.operstate === "UNKNOWN" && (i.addr_info ?? []).some(a => a.family === "inet" || a.family === "inet6")),
            ip: ((i.addr_info ?? []).find(a => a.family === "inet") ?? {}).local ?? "",
            red: (i.addr_info ?? []).filter(a => a.family === "inet").map(a => a.local + "/" + a.prefixlen)[0] ?? "",
            recibido: i.stats64?.rx?.bytes ?? 0      // WireGuard no dice si el servidor contesta: 0 es que no
        }));
        hayWg = d.wg === true;
        const t = d.ts;
        tailscale = !t ? null : {
            estado: t.BackendState,
            ip: (t.Self?.TailscaleIPs ?? [])[0] ?? "",
            nombre: t.Self?.HostName ?? "",
            // ShareeNode: aparatos de personas a quienes les compartiste un equipo. No tienen nombre ni se puede
            // entrar a ellos; `tailscale status` tampoco los muestra.
            pares: Object.values(t.Peer ?? {}).filter(p => !p.ShareeNode).map(p => ({ nombre: p.HostName, en_linea: p.Online, so: p.OS, ip: (p.TailscaleIPs ?? [])[0] ?? "" }))
                         .sort((a, b) => (b.en_linea - a.en_linea) || a.nombre.localeCompare(b.nombre))
        };
    }
    Process {
        id: red
        command: ["sh", "-c", 'ts=$(tailscale status --json 2>/dev/null); [ -n "$ts" ] || ts=null; '
            + 'busctl --system status org.freedesktop.NetworkManager >/dev/null 2>&1 && nm=true || nm=false; command -v wg-quick >/dev/null && wg=true || wg=false; '
            + 'printf \'{"addr":%s,"ruta":%s,"ts":%s,"nm":%s,"wg":%s}\' "$(ip -j -d -s addr show)" "$(ip -j route show default)" "$ts" "$nm" "$wg"']
        stdout: StdioCollector { onStreamFinished: con.leerRed(text) }
    }
    function releerRed() { if (!red.running) red.running = true; else otraVez.restart(); }
    Timer { id: otraVez; interval: 600; onTriggered: con.releerRed() }
    // Prender o apagar los puertos de cable. El sistema pide la contrasena (polkit); al reiniciar vuelven prendidos.
    function ordenRed(si) { return nm ? "nmcli device " + (si ? "connect" : "disconnect") : "networkctl " + (si ? "up" : "down"); }
    property bool cambiandoCable: false
    property string errorCable: ""         // se borra solo a los 10 s
    onErrorCableChanged: if (errorCable !== "") olvidaCable.restart()
    Timer { id: olvidaCable; interval: 10000; onTriggered: con.errorCable = "" }
    function ponerCable(si) {
        const cuales = interfaces.filter(i => i.tipo === "cable").map(i => i.nombre);
        if (cambiandoCable || cuales.length === 0) return;
        errorCable = ""; cambiandoCable = true;
        // Uno por uno: si se cancela el primero, no pregunta por los demas.
        cable.command = ["sh", "-c", 'que=$1; shift; for i; do $que "$i" || exit 1; done', "sh", ordenRed(si), ...cuales];
        cable.running = true;
    }
    Process {
        id: cable
        stderr: StdioCollector { id: errCable }
        onExited: codigo => {
            con.cambiandoCable = false;
            if (codigo !== 0) con.errorCable = /denied|authenti|authoriz|dismiss/i.test(errCable.text) ? "El cable no cambió: se canceló o faltó tu contraseña"
                                                : "El cable no cambió: " + (errCable.text.trim() || "no se pudo");
            con.releerRed();
        }
    }
    // ---- VPN: Tailscale y cada tunel de WireGuard se prenden por separado, y piden la contrasena (salvo
    // Tailscale a su operador: sudo tailscale set --operator=...). Aqui "tailscale" es una clave mas.
    property var tuneles: []                // agregados desde la barra: {nombre, redes}; /etc/wireguard solo lo lee root
    readonly property var nombresWg: [...new Set([...tuneles.map(t => t.nombre), ...interfaces.filter(i => i.tipo === "wireguard").map(i => i.nombre)])]
    property bool hayWg: false              // esta wg-quick
    property string cambiandoVpn: ""        // cual
    property string errorVpn: ""
    property string errorVpnDe: ""
    signal prendioVpn(string cual)
    onErrorVpnChanged: if (errorVpn !== "") olvidaVpn.restart()
    Timer { id: olvidaVpn; interval: 10000; onTriggered: con.errorVpn = "" }
    FileView {
        id: archivoTuneles
        path: Quickshell.statePath("tuneles.json")
        blockLoading: true
        printErrors: false
        onLoaded: try { con.tuneles = JSON.parse(text()).filter(t => /^[A-Za-z0-9_-]{1,15}$/.test(t.nombre) && Array.isArray(t.redes)); } catch (e) {}
    }
    function guardarTuneles(lista) { tuneles = lista; archivoTuneles.setText(JSON.stringify(lista) + "\n"); }

    function numeroIp(ip) { return ip.split(".").reduce((n, p) => n * 256 + Number(p), 0); }
    function seCruzan(a, b) {               // "192.168.1.0/24" y "192.168.1.7/24"
        const [ia, pa] = a.split("/"), [ib, pb] = b.split("/");
        const tam = Math.pow(2, 32 - Math.min(Number(pa), Number(pb)));
        return Math.floor(numeroIp(ia) / tam) === Math.floor(numeroIp(ib) / tam);
    }
    function todoPorAqui(nombre) { return (tuneles.find(t => t.nombre === nombre)?.redes ?? []).some(r => r.endsWith("/0") || r === "0.0.0.0/1"); }
    // El tunel lleva a la misma red en la que ya estas (en casa, con el de la casa): te quedarias sin ella.
    function choca(nombre) {
        const redes = (tuneles.find(t => t.nombre === nombre)?.redes ?? []).filter(r => !r.includes(":") && !/\/[01]$/.test(r));
        return interfaces.some(i => (i.tipo === "cable" || i.tipo === "wifi") && i.arriba && i.red !== "" && redes.some(r => seCruzan(r, i.red)));
    }

    function ponerVpn(cual, si) {
        if (cambiandoVpn !== "") return;
        errorVpn = ""; errorVpnDe = cual;
        if (cual === "tailscale" && si && tailscale?.estado === "NeedsLogin") { errorVpn = "Tailscale necesita que inicies sesión: tailscale login"; return; }
        cambiandoVpn = cual;
        vpnOrden.prende = si ? cual : "";
        const que = si ? "up" : "down";
        vpnOrden.command = cual === "tailscale" ? ["sh", "-c", 'tailscale "$1" 2>/dev/null </dev/null || exec pkexec tailscale "$1"', "sh", que]
            : tuneles.some(t => t.nombre === cual) ? ["pkexec", "wg-quick", que, cual] : [...ordenRed(si).split(" "), cual];
        vpnOrden.running = true;
    }
    function quitarTunel(nombre) {
        if (cambiandoVpn !== "") return;
        errorVpn = ""; errorVpnDe = nombre; cambiandoVpn = nombre;
        vpnOrden.quita = nombre;
        vpnOrden.command = ["pkexec", "sh", "-c", 'if [ -e "/sys/class/net/$1" ]; then wg-quick down "$1" || exit; fi; rm -f "/etc/wireguard/$1.conf"', "sh", nombre];
        vpnOrden.running = true;
    }
    Process {
        id: vpnOrden
        property string quita: ""
        property string prende: ""
        stderr: StdioCollector { id: errVpn }
        onExited: codigo => {
            con.cambiandoVpn = "";
            if (codigo === 126 || codigo === 127) con.errorVpn = "La VPN no cambió: se canceló o faltó tu contraseña";
            else if (codigo !== 0) con.errorVpn = "La VPN no cambió: " + (errVpn.text.trim().split("\n").pop() || "no se pudo");
            else if (prende !== "") con.prendioVpn(prende);
            else if (quita !== "") con.guardarTuneles(con.tuneles.filter(t => t.nombre !== quita));
            quita = ""; prende = "";
            con.releerRed();
        }
    }
    readonly property bool agregandoTunel: nuevoTunel.running
    function agregarTunel() { nuevoTunel.running = true; }
    Process {
        id: nuevoTunel
        command: ["python3", Qt.resolvedUrl("tunel.py").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "") return;
                const t = JSON.parse(text);
                con.guardarTuneles([...con.tuneles.filter(v => v.nombre !== t.nombre), t]);
            }
        }
    }
    // ---- modo avion: todas las antenas (WiFi, Bluetooth, celular) bloqueadas. rfkill avisa de cada cambio,
    // tambien si fue la tecla del teclado; escribir en /dev/rfkill se lo permite logind a quien esta sentado.
    property var antenas: ({})              // idx -> "soft hard"; "0 0" es libre
    readonly property bool hayAntenas: Object.keys(antenas).length > 0
    readonly property bool avion: hayAntenas && Object.values(antenas).every(a => a !== "0 0")
    readonly property bool avionFisico: Object.values(antenas).some(a => a.endsWith("1"))
    property bool cambiandoAvion: false
    property string errorAvion: ""          // se borra solo a los 10 s
    onErrorAvionChanged: if (errorAvion !== "") olvidaAvion.restart()
    Timer { id: olvidaAvion; interval: 10000; onTriggered: con.errorAvion = "" }
    property string wifiAntes: ""           // la tarjeta que estaba prendida: iwd no siempre la vuelve a prender
    function ponerAvion(si, tarjeta) {
        if (ordenAvion.running) return;
        errorAvion = ""; cambiandoAvion = true;
        if (si) wifiAntes = tarjeta;
        ordenAvion.command = si ? ["rfkill", "block", "all"]
            : nm ? ["rfkill", "unblock", "all"]
            : ["sh", "-c", 'rfkill unblock all || exit; [ -z "$1" ] || { sleep 1; busctl --system set-property net.connman.iwd "$1" net.connman.iwd.Device Powered b true; }', "sh", wifiAntes];
        ordenAvion.running = true;
    }
    Process {
        id: ordenAvion
        stderr: StdioCollector { id: errAvion }
        onExited: codigo => {
            con.cambiandoAvion = false;
            if (codigo !== 0) con.errorAvion = "No se pudo: " + (errAvion.text.trim() || "revisa rfkill");
            con.releerRed();
        }
    }
    Process {
        running: true
        command: ["stdbuf", "-oL", "rfkill", "event"]
        stdout: SplitParser {
            onRead: linea => {
                const m = linea.match(/idx (\d+) type \d+ op (\d) soft (\d) hard (\d)/);
                if (!m) return;
                const d = Object.assign({}, con.antenas);
                if (m[2] === "1") delete d[m[1]]; else d[m[1]] = m[3] + " " + m[4];
                con.antenas = d;
            }
        }
    }

    // `ip monitor` avisa de cada cambio; se juntan los avisos seguidos en una sola lectura.
    Process {
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "ip", "monitor", "link", "address", "route"]
        stdout: SplitParser { onRead: junta.restart() }
    }
    Timer { id: junta; interval: 400; onTriggered: con.releerRed() }
    // Tailscale no avisa quien se conecta: se pregunta con la ventanita abierta. Prenderlo o apagarlo si lo dice `ip monitor`.
    property bool atento: false
    Timer { running: con.atento; repeat: true; triggeredOnStart: true; interval: 10000; onTriggered: con.releerRed() }

    // ---- USB
    property var memorias: []       // {ruta, nombre, tam, montada, particiones: [{ruta, nombre, tam, montada, libre}]}
    function leerUsb(texto) {
        let d;
        try { d = JSON.parse(texto); } catch (e) { return; }
        const etiqueta = b => b.label || b.model || b.name;
        memorias = d.blockdevices.filter(b => b.type === "disk" && b.tran === "usb").map(b => {
            const partes = (b.children ?? []).map(p => ({ ruta: p.path, nombre: etiqueta(p), tam: p.size, montada: p.mountpoint ?? "", libre: p.fsavail ?? "" }));
            const todas = partes.length ? partes : [{ ruta: b.path, nombre: etiqueta(b), tam: b.size, montada: b.mountpoint ?? "", libre: b.fsavail ?? "" }];
            return { ruta: b.path, nombre: (b.vendor ? b.vendor.trim() + " " : "") + (b.model ?? b.name), tam: b.size, particiones: todas };
        });
    }
    Process {
        id: usb
        command: ["lsblk", "-J", "-o", "PATH,NAME,LABEL,MODEL,VENDOR,SIZE,TRAN,TYPE,MOUNTPOINT,FSAVAIL"]
        stdout: StdioCollector { onStreamFinished: con.leerUsb(text) }
    }
    function releerUsb() { if (!usb.running) usb.running = true; else otraUsb.restart(); }
    Timer { id: otraUsb; interval: 600; onTriggered: con.releerUsb() }
    Process {
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "udevadm", "monitor", "--udev", "--subsystem-match=block"]
        stdout: SplitParser { onRead: juntaUsb.restart() }
    }
    Timer { id: juntaUsb; interval: 500; onTriggered: con.releerUsb() }

    // Una orden a la vez; `usbDe` es la memoria a la que le toca (o la del ultimo error).
    property string usbDe: ""
    property string errorUsb: ""
    readonly property bool usbOcupada: mandaUsb.running
    Timer { id: olvidaUsb; interval: 10000; onTriggered: con.errorUsb = "" }
    Process {
        id: mandaUsb
        stderr: StdioCollector { id: quejaUsb }
        onExited: codigo => {
            const q = quejaUsb.text.trim();
            con.errorUsb = codigo === 0 || /NotAuthorizedDismissed/.test(q) ? ""
                : /busy|in use/i.test(q) ? "Está en uso. Cierra lo que tengas abierto de esta memoria."
                : q.split("\n").pop().replace(/^.*GDBus\.Error:[\w.]+: /, "") || "No se pudo.";
            olvidaUsb.restart();
            con.releerUsb();
        }
    }
    function mandar(memoria, guion, rutas) {
        if (mandaUsb.running) return;
        usbDe = memoria.ruta;
        errorUsb = "";
        mandaUsb.command = ["sh", "-c", guion, "sh", ...rutas];
        mandaUsb.running = true;
    }
    function montar(memoria, particiones) { mandar(memoria, 'm=0; for p; do udisksctl mount -b "$p" || m=1; done; exit $m', particiones.map(p => p.ruta)); }
    function expulsar(memoria) {
        mandar(memoria, 'd=$1; shift; for p; do udisksctl unmount -b "$p" || exit 1; done; udisksctl power-off -b "$d"',
               [memoria.ruta, ...memoria.particiones.filter(p => p.montada).map(p => p.ruta)]);
    }
    function abrir(carpeta) { Quickshell.execDetached(["kitty", "--class", "yazi", "-e", "yazi", carpeta]); }

    Component.onCompleted: { releerRed(); releerUsb(); }
}
