#!/usr/bin/env python3
"""Lo que la seccion Aspecto lee al abrirse: JSON {cursores, temas, iconos, ajustes}.
`ajustes`: lo de gsettings que ven las otras apps ({} si no hay gsettings).   --prueba revisa el lector."""
import json, os, subprocess, sys, tempfile

CLAVES = ("color-scheme", "gtk-theme", "icon-theme", "cursor-theme", "cursor-size", "font-name", "font-antialiasing", "font-hinting")
CASA = os.path.expanduser("~")
DATOS = [os.environ.get("XDG_DATA_HOME") or CASA + "/.local/share"] + (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")


def carpetas(raices, sirve):
    nombres = set()
    for r in raices:
        try:
            nombres.update(n for n in os.listdir(r) if n != "default" and sirve(os.path.join(r, n)))
        except OSError:
            pass
    return sorted(nombres, key=str.lower)


def es_iconos(d):
    try:
        with open(d + "/index.theme", encoding="utf-8", errors="replace") as a:
            return os.path.basename(d) != "hicolor" and "\nDirectories=" in a.read()
    except OSError:
        return False


def valor(texto):
    t = texto.strip()
    if t.startswith("uint32 "):
        t = t[7:]
    if len(t) > 1 and t[0] == t[-1] and t[0] in "'\"":
        return t[1:-1]
    return int(t) if t.lstrip("-").isdigit() else t


def gsettings(clave):
    try:
        r = subprocess.run(["gsettings", "get", "org.gnome.desktop.interface", clave], capture_output=True, text=True, timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return valor(r.stdout) if r.returncode == 0 else None


def listas(datos, casa):
    temas = carpetas([casa + "/.themes"] + [d + "/themes" for d in datos], lambda d: os.path.isfile(d + "/gtk-3.0/gtk.css") or os.path.isfile(d + "/gtk-4.0/gtk.css"))
    iconos = [casa + "/.icons"] + [d + "/icons" for d in datos]
    return {"cursores": carpetas(iconos, lambda d: os.path.isdir(d + "/cursors")),
            # Adwaita y Adwaita-dark vienen dentro de GTK: no tienen carpeta.
            "temas": sorted(set(temas) | {"Adwaita", "Adwaita-dark"}, key=str.lower),
            "iconos": carpetas(iconos, es_iconos)}


def prueba():
    with tempfile.TemporaryDirectory() as d:
        for r in ("share/icons/Flechas/cursors", "share/icons/default/cursors", "share/themes/Oscuro/gtk-3.0", "share/themes/Vacio", ".icons/Mios/cursors"):
            os.makedirs(f"{d}/{r}")
        open(d + "/share/themes/Oscuro/gtk-3.0/gtk.css", "w").close()
        os.makedirs(d + "/share/icons/Dibujos")
        with open(d + "/share/icons/Dibujos/index.theme", "w") as a:
            a.write("[Icon Theme]\nDirectories=16x16\n")
        r = listas([d + "/share", d + "/no"], d)
        assert r == {"cursores": ["Flechas", "Mios"], "temas": ["Adwaita", "Adwaita-dark", "Oscuro"], "iconos": ["Dibujos"]}, r
    assert valor("'Adwaita Sans 11'\n") == "Adwaita Sans 11" and valor("24\n") == 24 and valor("uint32 0") == 0
    print("bien")


if __name__ == "__main__":
    if "--prueba" in sys.argv:
        prueba()
    else:
        leidos = {c: gsettings(c) for c in CLAVES}
        print(json.dumps({**listas(DATOS, CASA), "ajustes": {c: v for c, v in leidos.items() if v is not None}}))
