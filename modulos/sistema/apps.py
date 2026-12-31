#!/usr/bin/env python3
"""Apps predeterminadas e inicio de sesion, con archivos .desktop.
apps.py predeterminadas | poner <clave> <id> | inicio | prender <id> 1|0 | agregar <id> | quitar <id> | --prueba"""
import configparser, json, os, shutil, subprocess, sys

# clave, nombre en pantalla, tipos (el primero es el que se consulta)
TIPOS = [
    ("navegador", "Navegador", "x-scheme-handler/http x-scheme-handler/https text/html"),
    ("correo", "Correo", "x-scheme-handler/mailto"),
    ("archivos", "Archivos", "inode/directory"),
    ("editor", "Editor de texto", "text/plain"),
    ("imagenes", "Imágenes", "image/png image/jpeg image/gif image/webp image/bmp image/svg+xml image/tiff"),
    ("video", "Video", "video/mp4 video/x-matroska video/webm video/quicktime video/x-msvideo video/mpeg"),
    ("musica", "Música", "audio/mpeg audio/flac audio/ogg audio/x-wav audio/mp4 audio/x-opus+ogg"),
    ("pdf", "PDF", "application/pdf"),
    ("comprimidos", "Archivos comprimidos", "application/zip application/x-tar application/x-compressed-tar application/x-xz-compressed-tar "
                    "application/x-zstd-compressed-tar application/x-7z-compressed application/vnd.rar application/gzip"),
]
CASA = os.path.expanduser("~")


def xdg(var, fabrica):
    v = os.environ.get(var, "")
    return v if os.path.isabs(v) else os.path.join(CASA, fabrica)


def listas(var, fabrica):
    return [d for d in (os.environ.get(var) or fabrica).split(":") if os.path.isabs(d)]


def leer(ruta):
    """El grupo [Desktop Entry] o None."""
    c = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",), comment_prefixes=("#",))
    c.optionxform = str
    try:
        with open(ruta, encoding="utf-8", errors="replace") as f:
            c.read_file(f)
        return dict(c["Desktop Entry"])
    except (OSError, configparser.Error, KeyError):
        return None


def nombre(e, ident):
    return e.get("Name[es]") or e.get("Name") or ident.removesuffix(".desktop")


def sirve(e):
    return not e.get("TryExec") or shutil.which(e["TryExec"]) is not None


def aqui(e):
    mios = set((os.environ.get("XDG_CURRENT_DESKTOP") or "niri").split(":"))
    lista = lambda k: {x for x in e.get(k, "").split(";") if x}
    return not (lista("OnlyShowIn") and not mios & lista("OnlyShowIn")) and not mios & lista("NotShowIn")


def apps():
    """{id: (entrada, ruta)}: manda la primera carpeta, como en XDG."""
    datos = xdg("XDG_DATA_HOME", ".local/share")
    carpetas = [datos] + listas("XDG_DATA_DIRS", "/usr/local/share:/usr/share")
    carpetas += [os.path.join(datos, "flatpak/exports/share"), "/var/lib/flatpak/exports/share"]
    vistas, sale = set(), {}
    for base in dict.fromkeys(os.path.join(c.rstrip("/"), "applications") for c in carpetas):
        for raiz, _, archivos in os.walk(base):
            for a in archivos:
                if not a.endswith(".desktop"):
                    continue
                ruta = os.path.join(raiz, a)
                ident = os.path.relpath(ruta, base).replace("/", "-")
                if ident in vistas:
                    continue
                vistas.add(ident)
                e = leer(ruta)
                if e and e.get("Type") == "Application" and e.get("Hidden") != "true" and sirve(e):
                    sale[ident] = (e, ruta)
    return sale


def opciones(todas, filtro, actual=""):
    l = [{"valor": i, "texto": nombre(e, i)} for i, (e, _) in todas.items() if i == actual or (e.get("NoDisplay") != "true" and filtro(e))]
    return sorted(l, key=lambda o: o["texto"].lower())


def declara(e, tipos):
    return bool(set(e.get("MimeType", "").split(";")) & set(tipos))


def consultar(*orden):
    try:
        return subprocess.run(orden, capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def terminales():
    return os.path.join(xdg("XDG_CONFIG_HOME", ".config"), "xdg-terminals.list")


def predeterminadas():
    todas, sale = apps(), []
    for clave, texto, tipos in TIPOS:
        tipos = tipos.split()
        actual = consultar("xdg-mime", "query", "default", tipos[0])
        sale.append({"clave": clave, "etiqueta": texto, "actual": actual, "opciones": opciones(todas, lambda e: declara(e, tipos), actual)})
    if shutil.which("xdg-terminal-exec"):     # sin el, nadie lee xdg-terminals.list
        try:
            with open(terminales()) as f:
                actual = next((l.strip() for l in f if l.strip() and l[0] not in "#-+/"), "")
        except OSError:
            actual = ""
        sale.append({"clave": "terminal", "etiqueta": "Terminal", "actual": actual,
                     "opciones": opciones(todas, lambda e: "TerminalEmulator" in e.get("Categories", "").split(";"), actual)})
    return sale


def poner(clave, ident):
    todas = apps()
    if ident not in todas:
        raise ValueError("Esa aplicación ya no está instalada")
    if clave == "terminal":
        try:
            with open(terminales()) as f:
                resto = [l for l in f.read().splitlines() if l.strip() != ident]
        except OSError:
            resto = []
        escribir(terminales(), "\n".join([ident] + resto) + "\n")
        return
    tipos = next(t.split() for c, _, t in TIPOS if c == clave)
    # El navegador se queda con sus tres tipos; las demas, solo con los que dicen abrir.
    suyos = tipos if clave == "navegador" else [t for t in tipos if declara(todas[ident][0], [t])]
    if clave == "navegador" and shutil.which("xdg-settings"):
        subprocess.run(["xdg-settings", "set", "default-web-browser", ident], capture_output=True, timeout=20)
    subprocess.run(["xdg-mime", "default", ident, *suyos], check=True, capture_output=True, timeout=20)


# ---- inicio de sesion
def propias():
    return os.path.join(xdg("XDG_CONFIG_HOME", ".config"), "autostart")


def del_sistema():
    return [os.path.join(d, "autostart") for d in listas("XDG_CONFIG_DIRS", "/etc/xdg")]


def en_sistema(ident):
    return next((r for d in del_sistema() if os.path.isfile(r := os.path.join(d, ident))), "")


def escribir(ruta, texto):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta + ".nuevo", "w", encoding="utf-8") as f:
        f.write(texto)
    os.replace(ruta + ".nuevo", ruta)


def con(texto, claves):
    """El .desktop con esas claves puestas en [Desktop Entry] (None: quitada). Lo demas queda igual."""
    sale, dentro = [], False
    nuevas = [f"{k}={v}" for k, v in claves.items() if v is not None]
    for linea in texto.splitlines():
        if linea.startswith("["):
            dentro = linea.strip() == "[Desktop Entry]"
            sale.append(linea)
            if dentro:
                sale += nuevas
        elif not (dentro and linea.partition("=")[0].strip() in claves):
            sale.append(linea)
    return "\n".join(sale) + "\n"


def revisar_id(ident):
    if "/" in ident or ident.startswith(".") or not ident.endswith(".desktop"):
        raise ValueError("Nombre de archivo no válido")
    return ident


def texto_de(ruta):
    with open(ruta, encoding="utf-8", errors="replace") as f:
        return f.read()


def inicio():
    rutas = {}
    for d in [propias()] + del_sistema():
        if os.path.isdir(d):
            for a in os.listdir(d):
                if a.endswith(".desktop"):
                    rutas.setdefault(a, os.path.join(d, a))
    sale = []
    for ident, ruta in rutas.items():
        e = leer(ruta)
        s = leer(en_sistema(ident)) if en_sistema(ident) else None
        if e is not None and "Exec" not in e and s:     # un Hidden=true suelto: los datos son los del sistema
            e = {**s, **e}
        # Solo lo que systemd lanzaria en esta sesion.
        if not e or e.get("Type", "Application") != "Application" or "Exec" not in e or not aqui(e) or not sirve(e) \
                or "X-GNOME-Autostart-Phase" in e or e.get("X-systemd-skip") == "true" or e.get("X-GNOME-HiddenUnderSystemd") == "true":
            continue
        sale.append({"id": ident, "nombre": nombre(e, ident), "activa": e.get("Hidden") != "true",
                     "propia": e.get("X-Escritorio") == "true", "sistema": s is not None})
    ya = {x["id"] for x in sale}
    return {"entradas": sorted(sale, key=lambda x: (not x["propia"], x["nombre"].lower())),
            "apps": opciones({i: a for i, a in apps().items() if i not in ya and "Exec" in a[0]}, lambda e: True)}


def prender(ident, si):
    mia, suya = os.path.join(propias(), revisar_id(ident)), en_sistema(ident)
    if not os.path.isfile(mia):
        if not si:
            escribir(mia, con(texto_de(suya), {"Hidden": "true", "X-Escritorio-Copia": "true"}))
    elif not si:
        escribir(mia, con(texto_de(mia), {"Hidden": "true"}))
    elif suya and ((leer(mia) or {}).get("X-Escritorio-Copia") == "true" or "Exec" not in (leer(mia) or {})):
        os.remove(mia)      # la copia solo servia para apagarla
    else:
        escribir(mia, con(texto_de(mia), {"Hidden": None}))


def agregar(ident):
    revisar_id(ident)
    if os.path.isfile(os.path.join(propias(), ident)) or en_sistema(ident):
        return prender(ident, True)
    ruta = apps()[ident][1]
    escribir(os.path.join(propias(), ident),
             con(texto_de(ruta), {"X-Escritorio": "true", "Hidden": None, "NoDisplay": None, "OnlyShowIn": None, "NotShowIn": None}))


def quitar(ident):
    ruta = os.path.join(propias(), revisar_id(ident))
    if (leer(ruta) or {}).get("X-Escritorio") != "true":
        raise ValueError("Solo se quitan las que agregaste aquí")
    os.remove(ruta)


def prueba():
    import tempfile
    d = tempfile.mkdtemp()
    os.environ.update(XDG_CONFIG_HOME=d + "/conf", XDG_DATA_HOME=d + "/datos", XDG_DATA_DIRS=d + "/sis",
                      XDG_CONFIG_DIRS=d + "/etc", XDG_CURRENT_DESKTOP="niri")
    base = "[Desktop Entry]\nType=Application\nName={}\nExec=true %u\n"
    escribir(d + "/etc/autostart/a.desktop", base.format("A"))
    escribir(d + "/etc/autostart/g.desktop", base.format("G") + "OnlyShowIn=GNOME;\n")
    escribir(d + "/sis/applications/v.desktop", base.format("Visor") + "MimeType=image/png;\n\n[Desktop Action x]\nName=X\n")
    assert [x["id"] for x in inicio()["entradas"]] == ["a.desktop"]
    prender("a.desktop", False)
    assert not inicio()["entradas"][0]["activa"] and "Hidden=true" in texto_de(d + "/conf/autostart/a.desktop")
    prender("a.desktop", True)
    assert inicio()["entradas"][0]["activa"] and not os.path.exists(d + "/conf/autostart/a.desktop")
    agregar("v.desktop")
    v = next(x for x in inicio()["entradas"] if x["id"] == "v.desktop")
    assert v["propia"] and v["activa"]
    prender("v.desktop", False)
    prender("v.desktop", True)
    assert leer(d + "/conf/autostart/v.desktop")["X-Escritorio"] == "true"
    quitar("v.desktop")
    assert not os.path.exists(d + "/conf/autostart/v.desktop")
    for malo in ("a.desktop", "../x.desktop"):
        try:
            quitar(malo)
            raise AssertionError(malo)
        except ValueError:
            pass
    assert opciones(apps(), lambda e: declara(e, ["image/png"])) == [{"valor": "v.desktop", "texto": "Visor"}]
    shutil.rmtree(d)
    print("apps.py: bien")


if __name__ == "__main__":
    que, resto = sys.argv[1], sys.argv[2:]
    if que == "--prueba":
        prueba()
        sys.exit()
    try:
        if que in ("predeterminadas", "inicio"):
            print(json.dumps(globals()[que]()))
        elif que == "prender":
            prender(resto[0], resto[1] == "1")
        else:
            {"poner": poner, "agregar": agregar, "quitar": quitar}[que](*resto)
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as e:
        sys.exit(str(e))
