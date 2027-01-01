#!/usr/bin/env python3
"""El firewall ufw para los ajustes (Firewall.qml).
  firewall.py leer                          {"hay", "prendido", "reglas": [{"puerto", "proto", "de": [...], "propia"}]}   sin contrasena
  firewall.py prender | apagar
  firewall.py permitir|quitar 22000/tcp 1714:1764/udp ...      solo para la red local
Cambiar algo pide la contrasena (pkexec), una vez por cambio."""
import json, os, re, sys

ETC = os.environ.get("UFW_ETC", "/etc/ufw")
LOCAL = ["192.168.0.0/16", "10.0.0.0/8", "172.16.0.0/12", "fe80::/10"]     # las redes privadas: la de casa, sea cual sea
CUALQUIERA = ("0.0.0.0/0", "::/0")


def texto(nombre):
    try:
        with open(f"{ETC}/{nombre}") as f:
            return f.read()
    except OSError:
        return ""


def leer():
    reglas = {}
    for linea in (texto("user.rules") + texto("user6.rules")).splitlines():
        m = re.match(r"### tuple ### (\S+) (\S+) (\S+) (\S+) (\S+) (\S+) (.*)", linea)
        if not m or m[1].split("_")[0] not in ("allow", "limit"):
            continue
        _, proto, puerto, destino, origen, de, resto = m.groups()
        resto = re.sub(r"\s*comment=\S*", "", resto)
        # Con app, interfaz, salida u otro destino: se ve, pero no se toca desde aqui.
        propia = m[1] == "allow" and resto == "in" and destino in CUALQUIERA and origen == "any" and proto in ("tcp", "udp") and puerto != "any"
        r = reglas.setdefault((puerto, proto, propia), {"puerto": puerto, "proto": proto, "de": [], "propia": propia})
        r["de"].append("cualquiera" if de in CUALQUIERA else de)
    return {"hay": os.path.exists("/usr/bin/ufw"), "prendido": bool(re.search(r"^ENABLED=yes", texto("ufw.conf"), re.M)), "reglas": list(reglas.values())}


def ordenes(que, puertos):
    """Lo que se le pide a ufw: una lista de argumentos por orden."""
    if que in ("prender", "apagar"):
        return [["--force", "enable"]] if que == "prender" else [["disable"]]
    hechas, hay = [], {(r["puerto"], r["proto"]): r["de"] for r in leer()["reglas"] if r["propia"]}
    for p in puertos:
        m = re.fullmatch(r"(\d{1,5})(?::(\d{1,5}))?/(tcp|udp)", p)
        if not m or not 0 < int(m[1]) <= int(m[2] or m[1]) <= 65535:
            sys.exit(f"No es un puerto: {p}")
        puerto, proto = p.split("/")
        if que == "permitir":
            hechas += [["allow", "from", red, "to", "any", "port", puerto, "proto", proto] for red in LOCAL]
        else:
            for de in dict.fromkeys(hay.get((puerto, proto), [])):
                hechas.append(["delete", "allow", "from", "any" if de == "cualquiera" else de, "to", "any", "port", puerto, "proto", proto])
    return hechas


def main():
    que, *resto = sys.argv[1:] or ["leer"]
    if que == "leer":
        return print(json.dumps(leer()))
    if que not in ("prender", "apagar", "permitir", "quitar"):
        sys.exit(__doc__)
    todas = ordenes(que, resto)
    if todas:
        # Una orden por renglon; sh las parte por espacios (ninguna lleva otra cosa que letras, numeros, : / . y -).
        os.execvp("pkexec", ["pkexec", "sh", "-c", 'printf "%s\\n" "$1" | while read -r o; do /usr/bin/ufw $o >/dev/null </dev/null || exit 1; done', "sh", "\n".join(" ".join(o) for o in todas)])


if __name__ == "__main__":
    main()
