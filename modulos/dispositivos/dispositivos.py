#!/usr/bin/env python3
"""Lo que los ajustes de Dispositivos necesitan saber del equipo. Solo lee.
  dispositivos.py            JSON {aparatos, distribuciones, sistema, wlsunset}
  dispositivos.py --prueba   revisa los lectores
ESCRITORIO_RAIZ cambia la raiz de /sys, /run/udev y /usr/share (para probar sin los aparatos)."""
import gettext, glob, json, os, re, shutil, subprocess, sys, tempfile, unicodedata

CLASES = {"ID_INPUT_TOUCHPAD": "touchpad", "ID_INPUT_POINTINGSTICK": "trackpoint",
          "ID_INPUT_TABLET": "tableta", "ID_INPUT_TOUCHSCREEN": "tactil"}


def aparatos(raiz="/"):
    hay = dict.fromkeys(CLASES.values(), False)
    for ruta in glob.glob(os.path.join(raiz, "sys/class/input/event*/dev")):
        try:
            with open(ruta) as a:
                numero = a.read().strip()
            with open(os.path.join(raiz, "run/udev/data/c" + numero), errors="replace") as a:
                datos = a.read().splitlines()
        except OSError:
            continue
        for clave, nombre in CLASES.items():
            if f"E:{clave}=1" in datos:
                hay[nombre] = True
    return hay


def llano(t):
    return "".join(c for c in unicodedata.normalize("NFD", t.lower()) if not unicodedata.combining(c))


def distribuciones(texto, traducir=lambda t: t):
    """De evdev.lst: [{valor: "latam|", texto: "Español (latinoamericano) · latam"}], por nombre."""
    seccion, sale = "", []
    for linea in texto.splitlines():
        if linea.startswith("!"):
            seccion = linea[1:].strip()
            continue
        partes = linea.split(None, 1)
        if len(partes) < 2:
            continue
        if seccion == "layout" and partes[0] != "custom":
            sale.append({"valor": partes[0] + "|", "texto": f"{traducir(partes[1].strip())} · {partes[0]}"})
        elif seccion == "variant":
            m = re.match(r"(\S+): (.*)", partes[1].strip())
            if m:
                sale.append({"valor": f"{m[1]}|{partes[0]}", "texto": f"{traducir(m[2])} · {m[1]} {partes[0]}"})
    return sorted(sale, key=lambda x: llano(x["texto"]))


def localed(texto):
    """De `localectl status`: lo que niri usa si tu config.kdl no dice distribucion."""
    v = dict(re.findall(r"^\s*X11 (Layout|Variant|Options|Model):[ \t]*(.*?)\s*$", texto, re.M))
    return {k.lower(): v.get(k, "") for k in ("Layout", "Variant", "Options", "Model")}


def leer():
    raiz = os.environ.get("ESCRITORIO_RAIZ") or "/"
    try:
        with open("/usr/share/X11/xkb/rules/evdev.lst", encoding="utf-8") as a:
            lista = a.read()
    except OSError:
        lista = ""
    try:
        estado = subprocess.run(["localectl", "status"], capture_output=True, text=True, timeout=5,
                                env=dict(os.environ, LC_ALL="C")).stdout
    except (OSError, subprocess.TimeoutExpired):
        estado = ""
    es = gettext.translation("xkeyboard-config", languages=["es"], fallback=True)
    print(json.dumps({"aparatos": aparatos(raiz), "distribuciones": distribuciones(lista, es.gettext),
                      "sistema": localed(estado), "wlsunset": shutil.which("wlsunset") is not None}))


def prueba():
    r = tempfile.mkdtemp()
    os.makedirs(r + "/sys/class/input/event7")
    os.makedirs(r + "/run/udev/data")
    with open(r + "/sys/class/input/event7/dev", "w") as a:
        a.write("13:71\n")
    with open(r + "/run/udev/data/c13:71", "w") as a:
        a.write("E:ID_INPUT=1\nE:ID_INPUT_TABLET=1\n")
    assert aparatos(r) == {"touchpad": False, "trackpoint": False, "tableta": True, "tactil": False}
    shutil.rmtree(r)
    d = distribuciones("! model\n  pc105  PC\n! layout\n  us  English (US)\n  es  Árabe\n! variant\n  intl  us: English (intl.)\n")
    assert [x["valor"] for x in d] == ["es|", "us|intl", "us|"], d
    s = localed("    VC Keymap: us\n   X11 Layout: us,latam\n  X11 Options: terminate:ctrl_alt_bksp\n")
    assert s == {"layout": "us,latam", "variant": "", "options": "terminate:ctrl_alt_bksp", "model": ""}, s
    print("bien")


if __name__ == "__main__":
    prueba() if "--prueba" in sys.argv else leer()
