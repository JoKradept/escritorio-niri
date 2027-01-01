#!/usr/bin/env python3
"""Puente con la configuracion de niri. Cada parte va en su propio archivo; de tu config.kdl solo
toca las teclas de un atajo, cuando lo cambias en los ajustes (niri no deja quitar un atajo desde otro archivo).
  niri.py leer                    JSON {valores, atajos, enlazado}: lo que dice tu configuracion (sin nuestras partes)
  niri.py escribir <parte>        guarda la entrada estandar en ~/.config/niri/escritorio-<parte>.kdl si niri la acepta
  niri.py enlazar                 agrega a config.kdl los include que falten (deja copia)
  niri.py atajo <teclas> <nuevas> cambia las teclas de un atajo donde este escrito (deja una copia por dia)
  niri.py --prueba                revisa el lector
niri recarga solo. `valores` va aplanado: {"layout.gaps": [14], "input.touchpad.tap": [true]}.
Las window-rule sin filtro van como "window-rule.*" y las de solo is-focused=false como "window-rule-sin-foco.*"."""
import json, os, re, shutil, subprocess, sys, tempfile, time

CARPETA = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "niri")
PARTES = ("aspecto", "ventanas", "entrada")
# niri no combina estas secciones: la ultima reemplaza entera a la anterior.
ENTERAS = re.compile(r"input\.(touchpad|mouse|trackpoint|trackball|tablet|touch|keyboard\.xkb)$|layout\.(struts|preset-column-widths|preset-window-heights|default-column-width)$|animations\.[a-z-]+$")

FICHA = re.compile(r'''\s*(?:
    (?P<nada>//[^\n]*|/\*.*?\*/|\\[ \t]*(?://[^\n]*)?\n)
  | (?P<crudo>r(?P<g>\#*)".*?"(?P=g))
  | (?P<crudo2>(?P<h>\#+)".*?"(?P=h))
  | (?P<texto>"(?:\\.|[^"\\])*")
  | (?P<quita>/-)
  | (?P<signo>[{};=]|(?<=\s)\n)
  | (?P<palabra>[^\s{};="\\]+)
)''', re.S | re.X)


def fichas(s):
    """Lista de (clase, valor). El salto de linea cierra un nodo, como el punto y coma."""
    i, sale = 0, []
    while i < len(s):
        m = re.compile(r"[ \t\r]+").match(s, i)
        if m:
            i = m.end()
            continue
        if s[i] == "\n":
            sale.append(("fin", None))
            i += 1
            continue
        m = FICHA.match(s, i)
        if not m:
            i += 1
            continue
        i = m.end()
        if m["nada"]:
            if m["nada"].startswith("//"):
                sale.append(("fin", None))
        elif m["crudo"] or m["crudo2"]:
            t = m["crudo"] or m["crudo2"]
            sale.append(("texto", t[t.index('"') + 1:t.rindex('"')]))
        elif m["texto"]:
            try:
                sale.append(("texto", json.loads(m["texto"], strict=False)))
            except ValueError:
                sale.append(("texto", m["texto"][1:-1]))
        elif m["quita"]:
            sale.append(("quita", None))
        elif m["signo"]:
            sale.append(("fin", None) if m["signo"] == ";" else ("signo", m["signo"]))
        else:
            sale.append(("palabra", m["palabra"]))
    return sale


def valor(p):
    p = p.lstrip("#") if p in ("#true", "#false", "#null") else p
    if p in ("true", "false", "null"):
        return {"true": True, "false": False, "null": None}[p]
    try:
        n = float(p.replace("_", ""))
        return int(n) if n == int(n) and "." not in p else n
    except ValueError:
        return p


def nodos(f, i=0):
    """[(nombre, args, props, hijos)], siguiente"""
    lista = []
    while i < len(f):
        clase, v = f[i]
        if clase == "fin":
            i += 1
            continue
        if (clase, v) == ("signo", "}"):
            return lista, i + 1
        fuera = clase == "quita"
        if fuera:
            i += 1
            while i < len(f) and f[i][0] == "fin":
                i += 1
            if i >= len(f):
                break
        nombre, args, props, hijos = str(f[i][1]), [], {}, None
        i += 1
        while i < len(f) and f[i][0] != "fin" and f[i] != ("signo", "}"):
            salta = f[i][0] == "quita"
            i += salta
            if i >= len(f):
                break
            c, v = f[i]
            if (c, v) == ("signo", "{"):
                dentro, i = nodos(f, i + 1)
                if not salta:
                    hijos = dentro
                break
            if i + 2 < len(f) and f[i + 1] == ("signo", "="):
                if not salta:
                    props[v] = f[i + 2][1] if f[i + 2][0] == "texto" else valor(f[i + 2][1])
                i += 3
                continue
            if not salta:
                args.append(v if c == "texto" else valor(v))
            i += 1
        if not fuera:
            lista.append((nombre, args, props, hijos))
    return lista, i


def incluir(ruta, vistos=(), leidos=None):
    """Los nodos del archivo con sus include en su lugar, sin nuestras partes. En `leidos` deja las rutas, en orden."""
    ruta = os.path.expanduser(ruta)
    real = os.path.realpath(ruta)       # niri busca los include junto al enlace, no junto al archivo real
    if real in vistos:
        return []
    try:
        with open(ruta, encoding="utf-8") as a:
            arbol, _ = nodos(fichas(a.read()))
    except OSError:
        return []
    if leidos is not None:
        leidos.append(ruta)
    sale = []
    for n in arbol:
        if n[0] == "include" and n[1]:
            if not re.fullmatch(r"escritorio-\w+\.kdl", os.path.basename(str(n[1][0]))):
                sale += incluir(os.path.join(os.path.dirname(ruta), os.path.expanduser(n[1][0])), (*vistos, real), leidos)
        else:
            sale.append(n)
    return sale


def aplanar(arbol, camino="", v=None):
    v = {} if v is None else v
    for nombre, args, props, hijos in arbol:
        if not camino and nombre == "window-rule":
            # Solo las reglas que valen para todas las ventanas (o para todas las sin foco).
            filtros = [(n, p) for n, _, p, _ in hijos or [] if n in ("match", "exclude")]
            destino = "window-rule" if not filtros else "window-rule-sin-foco" if filtros == [("match", {"is-focused": False})] else None
            if destino:
                aplanar([h for h in hijos or [] if h[0] not in ("match", "exclude")], destino, v)
            continue
        if not camino and nombre in ("binds", "layer-rule", "output", "workspace", "spawn-at-startup", "spawn-sh-at-startup"):
            continue
        aqui = f"{camino}.{nombre}" if camino else nombre
        if ENTERAS.match(aqui):
            for k in [k for k in v if k == aqui or k.startswith(aqui + ".")]:
                del v[k]
        if args or hijos is None:
            v[aqui] = args or [True]
        if nombre in ("on", "off"):
            v.pop(f"{camino}." + ("off" if nombre == "on" else "on"), None)
        for k, x in props.items():
            v[f"{aqui}.{k}"] = [x]
        if hijos:
            aplanar(hijos, aqui, v)
    return v


def atajos(arbol):
    """El ultimo gana si se repite. titulo: el de hotkey-overlay-title (null: escondido -> "")."""
    v = {}
    for nombre, _, _, hijos in arbol:
        if nombre == "binds":
            for teclas, _, props, accion in hijos or []:
                a = accion[0] if accion else ("", [], {}, None)
                if a[0] == "release" and a[3]:      # Mod { release { ... } }: lo que hace al soltarla
                    a = a[3][0]
                v[teclas.lower()] = {"teclas": teclas, "titulo": props.get("hotkey-overlay-title") or "",
                                     "accion": a[0], "args": [str(x) for x in a[1]]}
    return list(v.values())


def leer():
    arbol = incluir(os.path.join(CARPETA, "config.kdl"))
    print(json.dumps({"valores": aplanar(arbol), "atajos": atajos(arbol), "enlazado": not faltan()}))


def normal(teclas):
    *mods, t = teclas.lower().split("+")
    return {{"mod": "super", "win": "super", "control": "ctrl"}.get(m, m) for m in mods}, t


def renombrar(texto, vieja, nueva):
    """El texto con las teclas del ultimo atajo `vieja` cambiadas, o None si no esta. Se prueba cada lugar donde aparece
    y vale el que, al leerlo de nuevo, cambio ese atajo y nada mas: asi no se toca un comentario ni una cadena."""
    meta, _ = nodos(fichas(texto))
    sitio = None
    for n in meta:
        if n[0] == "binds":
            for i, b in enumerate(n[3] or []):
                if b[0] == vieja:
                    sitio = (n[3], i)
    if sitio is None:
        return None
    sitio[0][sitio[1]] = (nueva, *sitio[0][sitio[1]][1:])
    for m in re.finditer(r"(?<![^\s{};])" + re.escape(vieja) + r"(?![^\s{])", texto):
        otro = texto[:m.start()] + nueva + texto[m.end():]
        if nodos(fichas(otro))[0] == meta:
            return otro
    return None


def atajo(vieja, nueva):
    if not re.fullmatch(r"[A-Za-z0-9_]+(\+[A-Za-z0-9_]+)*", nueva):
        sys.exit("No se reconocen esas teclas.")
    leidos = []
    todos = atajos(incluir(os.path.join(CARPETA, "config.kdl"), leidos=leidos))
    if any(normal(a["teclas"]) == normal(nueva) and a["teclas"].lower() != vieja.lower() for a in todos):
        sys.exit("Esas teclas ya las usa otro atajo.")
    for ruta in reversed(leidos):       # el ultimo gana
        with open(ruta, encoding="utf-8") as a:
            texto = a.read()
        otro = renombrar(texto, vieja, nueva)
        if otro is not None:
            copia = ruta + time.strftime(".bak-%Y-%m-%d-atajos")
            if not os.path.exists(copia):
                shutil.copy2(ruta, copia)
            return guardar(ruta, otro)
    sys.exit("No se encontró ese atajo en tu configuracion.")


def faltan():
    try:
        with open(os.path.join(CARPETA, "config.kdl"), encoding="utf-8") as a:
            texto = a.read()
    except OSError:
        return []
    limpio = re.sub(r"^\s*//.*$", "", texto, flags=re.M)
    return [p for p in PARTES if f'"escritorio-{p}.kdl"' not in limpio]


def guardar(ruta, texto):
    junto = os.path.dirname(ruta)       # se valida junto al enlace: de ahi salen los include
    ruta = os.path.realpath(ruta)       # si es un enlace (dotfiles), se respeta
    fd, tmp = tempfile.mkstemp(dir=junto, prefix=".escritorio-", suffix=".kdl")
    with os.fdopen(fd, "w", encoding="utf-8") as a:
        a.write(texto)
    r = subprocess.run(["niri", "validate", "-c", tmp], capture_output=True, text=True)
    if r.returncode:
        os.unlink(tmp)
        sys.exit("niri no acepta el cambio: " + re.sub(r"\x1b\[[0-9;]*m", "", r.stderr).strip()[-600:])
    if os.path.exists(ruta):
        shutil.copymode(ruta, tmp)
    else:
        os.chmod(tmp, 0o644)
    shutil.move(tmp, ruta)      # el enlace puede llevar a otro disco


def escribir(parte):
    if parte not in PARTES:
        sys.exit("parte desconocida: " + parte)
    os.makedirs(CARPETA, exist_ok=True)
    guardar(os.path.join(CARPETA, f"escritorio-{parte}.kdl"), "// Lo escriben los ajustes del escritorio (Super+O). No lo edites: se reemplaza.\n" + sys.stdin.read())


def enlazar():
    ruta, falta = os.path.join(CARPETA, "config.kdl"), faltan()
    if not falta or not os.path.exists(ruta):
        return
    with open(ruta, encoding="utf-8") as a:
        texto = a.read()
    shutil.copy2(ruta, ruta + time.strftime(".bak-%Y-%m-%d-%H%M%S"))
    lineas = "".join(f'include optional=true "escritorio-{p}.kdl"\n' for p in falta)
    guardar(ruta, texto.rstrip("\n") + "\n\n// Lo que se elige en los ajustes del escritorio (Super+O). Va al final: manda sobre lo de arriba.\n" + lineas)


def prueba():
    global CARPETA
    CARPETA = tempfile.mkdtemp()
    with open(CARPETA + "/config.kdl", "w") as a:
        a.write('''// hola { "x"
input { keyboard { numlock; xkb { layout "us"; } }
    touchpad { tap
        natural-scroll // si
        accel-speed 0.2 } }
layout { gaps 16; /- border { width 4; }
    focus-ring { width 3; active-gradient from="#fff" to="#000" angle=45; } }
animations { window-open { custom-shader r"
  vec4 a() { return b; }
"; } }
binds { Mod+T hotkey-overlay-title="Abrir \\"kitty\\"" { spawn "kitty" "-e"; }
    Mod+Q { close-window; }
    /-Mod+Z { quit; }
    Mod+X hotkey-overlay-title=null { spawn-sh "a; b"; } }
window-rule { geometry-corner-radius 8; }
window-rule { match app-id="x"; geometry-corner-radius 3; }
window-rule { match is-focused=false; opacity 0.9; }
/-window-rule { geometry-corner-radius 1; }
include "otro.kdl"
include optional=true "falta.kdl"
include optional=true "escritorio-ventanas.kdl"
''')
    with open(CARPETA + "/otro.kdl", "w") as a:
        a.write('layout { gaps 14; }\ninput { touchpad { dwt; } }\nbinds { mod+q { quit; } }\n')
    with open(CARPETA + "/escritorio-ventanas.kdl", "w") as a:
        a.write("layout { gaps 99; }\n")
    arbol = incluir(CARPETA + "/config.kdl")
    v, b = aplanar(arbol), {x["teclas"].lower(): x for x in atajos(arbol)}
    assert v["layout.gaps"] == [14] and v["layout.focus-ring.width"] == [3] and v["layout.focus-ring.active-gradient.from"] == ["#fff"], v
    assert "layout.border.width" not in v and v["input.keyboard.numlock"] == [True] and v["input.keyboard.xkb.layout"] == ["us"], v
    assert v["input.touchpad.dwt"] == [True] and "input.touchpad.tap" not in v, v
    assert b["mod+t"]["titulo"] == 'Abrir "kitty"' and b["mod+t"]["args"] == ["kitty", "-e"] and b["mod+q"]["accion"] == "quit", b
    assert "mod+z" not in b and b["mod+x"] == {"teclas": "Mod+X", "titulo": "", "accion": "spawn-sh", "args": ["a; b"]}, b
    assert v["window-rule.geometry-corner-radius"] == [8] and v["window-rule-sin-foco.opacity"] == [0.9], v
    assert faltan() == ["aspecto", "entrada"]
    t = '// Mod+T { a; }\nbinds {\n  /-Mod+T { b; }\n  Mod+Y { spawn "Mod+T {"; } // Mod+T\n  Mod+T{ c; }\n  Mod+Tab { d; }\n}\n'
    assert renombrar(t, "Mod+T", "Mod+Shift+1") == t.replace("  Mod+T{ c", "  Mod+Shift+1{ c") and renombrar(t, "Mod+Z", "Mod+A") is None
    assert normal("Super+Shift+a") == normal("Shift+Mod+A") != normal("Mod+A")
    assert atajos([("binds", [], {}, [("Mod", [], {}, [("release", [], {}, [("spawn", ["x"], {}, None)])])])])[0]["accion"] == "spawn"
    shutil.rmtree(CARPETA)
    print("bien")


if __name__ == "__main__":
    a = sys.argv[1:]
    {"leer": leer, "enlazar": enlazar, "--prueba": prueba, "escribir": escribir, "atajo": atajo}[a[0]](*a[1:])
