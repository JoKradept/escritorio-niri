#!/usr/bin/env python3
"""Agrega un tunel de WireGuard: pide el .conf, lo revisa y lo guarda en /etc/wireguard (pide la contrasena).
Imprime {"nombre", "redes"} (sin llaves) si se agrego. `tunel.py --prueba` revisa el lector."""
import ipaddress, json, os, re, subprocess, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../nucleo"))

CLAVES = {"interface": "PrivateKey Address DNS MTU ListenPort FwMark Table".split(),
          "peer": "PublicKey PresharedKey AllowedIPs Endpoint PersistentKeepalive".split()}
GUARDAR = '[ ! -e "$1" ] || exit 17; mkdir -p -m 700 /etc/wireguard && umask 077 && cat > "$1"'


def nombrar(archivo):
    """Nombre valido de interfaz (15 letras). Los que la barra toma por otra cosa llevan wg- delante."""
    n = re.sub(r"[^A-Za-z0-9_-]+", "-", os.path.splitext(os.path.basename(archivo))[0]).strip("-") or "wg0"
    if re.match(r"(lo$|wl|docker|veth|br-|virbr|tailscale)", n):
        n = "wg-" + n
    return n[:15]


def revisar(texto):
    """(conf limpio, redes). Solo pasan claves conocidas: wg-quick corre PostUp y similares como administrador."""
    parte, sale, redes, vistas = None, [], [], set()
    for linea in texto.splitlines():
        linea = linea.split("#")[0].strip()
        if not linea:
            continue
        if linea.startswith("["):
            parte = linea.strip("[]").strip().lower()
            if parte not in CLAVES:
                raise ValueError("No parece un archivo de WireGuard")
            sale.append(f"[{parte.capitalize()}]")
            continue
        clave, igual, valor = (x.strip() for x in linea.partition("="))
        if not parte or not igual:
            raise ValueError("No parece un archivo de WireGuard")
        if re.fullmatch(r"(pre|post)(up|down)", clave, re.I):
            raise ValueError(f"Trae órdenes ({clave}) que correrían como administrador. Quita esa línea si no la necesitas")
        buena = next((c for c in CLAVES[parte] if c.lower() == clave.lower()), None)
        if not buena:
            raise ValueError(f"No reconozco la línea «{clave[:30]}»")
        if buena == "AllowedIPs":
            redes += [str(ipaddress.ip_network(r.strip(), strict=False)) for r in valor.split(",") if r.strip()]
        vistas.add(buena)
        sale.append(f"{buena} = {valor}")
    if not {"PrivateKey", "Address", "PublicKey", "Endpoint", "AllowedIPs"} <= vistas:
        raise ValueError("Está incompleto: le falta la llave, la dirección o el servidor")
    return "\n".join(sale) + "\n", redes


def avisar(titulo, detalle, grave=False):
    subprocess.run(["notify-send", "-a", "WireGuard", "-u", "critical" if grave else "normal", titulo, detalle])


def main():
    from archivo import elegir
    ruta = elegir("OpenFile", "Archivo .conf de WireGuard", {})
    if not ruta:
        return
    try:
        with open(ruta, encoding="utf-8") as f:
            conf, redes = revisar(f.read(65536))
    except (OSError, ValueError) as e:      # UnicodeDecodeError es ValueError
        texto = "No parece un archivo de WireGuard" if isinstance(e, UnicodeDecodeError) else str(e)
        return avisar("No se agregó el túnel", texto, True)
    nombre = nombrar(ruta)
    r = subprocess.run(["pkexec", "sh", "-c", GUARDAR, "sh", f"/etc/wireguard/{nombre}.conf"], input=conf, text=True, stderr=subprocess.DEVNULL)
    if r.returncode:
        porque = {17: f"Ya hay uno llamado {nombre}. Cambia el nombre del archivo", 126: "Se canceló", 127: "Faltó tu contraseña"}
        return avisar("No se agregó el túnel", porque.get(r.returncode, "No se pudo guardar"), True)
    print(json.dumps({"nombre": nombre, "redes": redes}))
    avisar("Túnel agregado", f"{nombre} ya está en Internet > VPN. Tu .conf tiene la llave: bórralo de {os.path.dirname(ruta)} si no lo necesitas.")


def prueba():
    bien = "[Interface]\nPrivateKey = a=\nAddress = 10.8.0.2/24\n\n[Peer]\nPublicKey = b=\nPresharedKey = c=\nAllowedIPs = 10.8.0.0/24, 192.168.1.5/24\nPersistentKeepalive = 25\nEndpoint = casa.example:51820\n"
    conf, redes = revisar(bien)
    assert redes == ["10.8.0.0/24", "192.168.1.0/24"] and "PrivateKey = a=" in conf
    for mal in ("hola", "", "[Otro]\n", bien + "PostUp = id\n", bien.replace("Address", "postup"), bien + "Raro = 1\n",
                bien.replace("10.8.0.0/24", "x"), "[Interface]\nPrivateKey = a=\n"):
        try:
            revisar(mal)
        except ValueError:
            continue
        raise AssertionError(mal)
    assert [nombrar(n) for n in ("/x/laptop-ana.conf", "wlan.conf", "mi casa ñ.conf", "un-nombre-larguisimo.conf")] == ["laptop-ana", "wg-wlan", "mi-casa", "un-nombre-largu"]
    print("bien")


prueba() if "--prueba" in sys.argv else main()
