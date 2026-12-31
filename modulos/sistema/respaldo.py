#!/usr/bin/env python3
"""Respaldo de los ajustes.  respaldo.py <accion> <carpeta de estado> <carpeta de la UI> [archivo]
accion: exportar | revisar | importar | restablecer.  Imprime JSON.  `respaldo.py --prueba` lo comprueba."""
import getpass, json, os, re, sys, time
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../nucleo"))

MARCA = "escritorio"
texto = lambda v: isinstance(v, str) and len(v) <= 300 and not any(ord(c) < 32 for c in v)
si_no = lambda v: isinstance(v, bool)
lista = lambda v: isinstance(v, list) and len(v) <= 100 and all(texto(x) for x in v)
uno = lambda *o: lambda v: v in o
numero = lambda a, b: lambda v: type(v) in (int, float) and a <= v <= b

# Lista blanca: lo que no esta aqui no sale ni entra. Fuera a proposito: tuneles, redes, portapapeles, usos,
# silenciadas, carpetas; y lo que prende el microfono o la camara, graba solo o ensena la ventana de WiFi.
ESTADOS = {
    "barra": {"fija": si_no, "fijos": lista, "espera": numero(0, 5000)},
    "avisos": {"modo": uno("normal", "discreto", "nomolestar"), "privado": si_no},
    "grabar": {**dict.fromkeys("puntero punteroVideo sonido privado guardar copiar soltar veloClaro recordar".split(), si_no),
               "lupa": texto, "retraso": numero(0, 60), "nombre": lambda v: texto(v) and "/" not in v,
               "formato": uno("png", "jpg", "webp"), "apagadas": lista, "camara": uno("izquierda", "derecha"),
               "estilos": lambda v: isinstance(v, dict) and simple(v)},
    "aplicaciones": {"orden": texto, "agrupar": texto, "arriba": texto, "abajo": texto},
}


def simple(v, hondo=0):
    """Datos chicos: nada de textos enormes ni estructuras sin fondo."""
    if v is None or isinstance(v, (bool, int, float)):
        return True
    if isinstance(v, str):
        return texto(v)
    if hondo > 3 or not isinstance(v, (list, dict)) or len(v) > 100:
        return False
    if isinstance(v, dict):
        return all(texto(k) and simple(x, hondo + 1) for k, x in v.items())
    return all(simple(x, hondo + 1) for x in v)


def personal(v):
    """Lleva la carpeta personal, el usuario o una ruta del equipo?"""
    if isinstance(v, dict):
        return any(personal(k) or personal(x) for k, x in v.items())
    if isinstance(v, list):
        return any(personal(x) for x in v)
    if not isinstance(v, str):
        return False
    casa, yo = os.path.expanduser("~"), getpass.getuser()
    return (len(casa) > 1 and casa in v) or re.search(rf"(?<![a-z0-9]){re.escape(yo)}(?![a-z0-9])", v, re.I) is not None \
        or re.match(r"(~|\$HOME|file:|/)", v) is not None


def leer(ruta):
    try:
        with open(ruta, encoding="utf-8") as f:
            d = json.load(f)
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError):
        return {}


def escribir(ruta, d):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta + ".nuevo", "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, indent=2)
        f.write("\n")
    os.replace(ruta + ".nuevo", ruta)


def carpeta():
    v = os.environ.get("XDG_CONFIG_HOME", "")
    return os.path.join(v if os.path.isabs(v) else os.path.expanduser("~/.config"), "escritorio")


def ajustes():
    return leer(os.path.join(carpeta(), "ajustes.json"))


def codigo(raiz):
    """El codigo de la UI: dice que claves de ajustes.json existen, sin una tabla que se quede vieja."""
    todo = []
    for sub in ("nucleo", "modulos"):
        for r, _, archivos in os.walk(os.path.join(raiz, sub)):
            for a in archivos:
                if a.endswith((".qml", ".js")):
                    with open(os.path.join(r, a), encoding="utf-8") as f:
                        todo.append(f.read())
    return "\n".join(todo)


def vale(clave, v, fuente):
    seccion = clave.partition(".")[0]
    if clave == "aspecto.antes" or not re.fullmatch(r"[a-z]+\.[\w.\-]{1,80}", clave) or not re.search(rf"""["'`]{seccion}\.""", fuente) or not simple(v):
        return False
    # Si el codigo dice el valor de fabrica, el tipo tiene que ser el mismo.
    m = re.search(rf"""Preferencias\.leer\(\s*["']{re.escape(clave)}["']\s*,\s*(true|false|-?\d|["'])""", fuente)
    if not m:
        return True
    f = m.group(1)
    return si_no(v) if f in ("true", "false") else isinstance(v, str) if f in "\"'" else type(v) in (int, float)


def juntar(estado, raiz, filtrar):
    sale, omitidos = {MARCA: 1}, []
    buenos = {}
    for k, v in ajustes().items():
        if filtrar and k == "aspecto.antes":
            continue        # lo que tenia este equipo
        if filtrar and (k.endswith(".destino") or personal(k) or personal(v)):      # destino: el monitor, con su serie
            omitidos.append(k)
        else:
            buenos[k] = v
    sale["ajustes"] = buenos
    for nombre, tabla in ESTADOS.items():
        d = leer(os.path.join(estado, nombre + ".json"))
        sale[nombre] = {}
        for k in tabla:
            if k in d and filtrar and personal(d[k]):
                omitidos.append(f"{nombre}.{k}")
            elif k in d:
                sale[nombre][k] = d[k]
    sale["modulos"] = leer(os.path.join(raiz, "modulos.json"))
    return sale, omitidos


def validar(d, raiz):
    """(lo bueno, lo ignorado)."""
    if not isinstance(d, dict) or d.get(MARCA) != 1:
        raise ValueError("Ese archivo no es un respaldo de estos ajustes")
    fuente, ignorado = codigo(raiz), [k for k in d if k not in (MARCA, "ajustes", "modulos", *ESTADOS)]
    modulos = leer(os.path.join(raiz, "modulos.json"))
    tablas = {"ajustes": lambda k, v: vale(k, v, fuente),
              "modulos": lambda k, v: k in modulos and si_no(v) and (v or k not in ("ajustes", "sistema", "bloqueo", "permisos")),
              **{n: (lambda t: lambda k, v: k in t and t[k](v))(t) for n, t in ESTADOS.items()}}
    bueno = {}
    for parte, pasa in tablas.items():
        bueno[parte] = {}
        for k, v in (d.get(parte) if isinstance(d.get(parte), dict) else {}).items():
            if pasa(k, v):
                bueno[parte][k] = v
            else:
                ignorado.append(f"{parte}.{k}")
    return bueno, ignorado


def abrir_respaldo(ruta):
    if os.path.getsize(ruta) > 1_000_000:
        raise ValueError("Ese archivo es demasiado grande para ser un respaldo")
    with open(ruta, encoding="utf-8") as f:
        return json.load(f)


def copia(estado, raiz):
    """Todo lo de antes (sin filtrar: no sale del equipo), con el mismo formato: se puede importar."""
    ruta = os.path.join(carpeta(), time.strftime("antes-%Y%m%d-%H%M%S.json"))
    escribir(ruta, juntar(estado, raiz, False)[0])
    return ruta


def poner_estados(estado, raiz, partes):
    """partes: {nombre: {clave: valor}}; valor None quita la clave. Lo demas de cada archivo se queda."""
    for nombre, cambios in partes.items():
        ruta = os.path.join(raiz, "modulos.json") if nombre == "modulos" else os.path.join(estado, nombre + ".json")
        antes = leer(ruta)
        d = {k: v for k, v in {**antes, **cambios}.items() if v is not None}
        if d != antes:
            escribir(ruta, d)


def importar(estado, raiz, ruta):
    bueno, _ = validar(abrir_respaldo(ruta), raiz)
    antes = copia(estado, raiz)
    mios = {k: v for k, v in ajustes().items() if personal(k) or personal(v)}   # no vienen en el archivo: se quedan
    nuevos = {**mios, **bueno.pop("ajustes")}
    poner_estados(estado, raiz, bueno)
    return {"ajustes": nuevos, "copia": antes}


def restablecer(estado, raiz):
    antes = copia(estado, raiz)
    partes = {n: dict.fromkeys(t) for n, t in ESTADOS.items()}
    partes["modulos"] = dict.fromkeys(leer(os.path.join(raiz, "modulos.json")), True)
    poner_estados(estado, raiz, partes)
    return {"ajustes": {}, "copia": antes}


def elegir_archivo(guardar):
    from archivo import elegir
    from gi.repository import GLib
    if guardar:
        return elegir("SaveFile", "Guardar mis ajustes", {"current_name": GLib.Variant("s", time.strftime("mis-ajustes-%Y-%m-%d.json"))})
    return elegir("OpenFile", "Elegir un respaldo de ajustes", {})


def hacer(accion, estado, raiz, ruta=""):
    if accion == "exportar":
        ruta = ruta or elegir_archivo(True)
        if not ruta:
            return {}
        d, omitidos = juntar(estado, raiz, True)
        escribir(ruta, d)
        return {"ruta": ruta, "omitidos": omitidos}
    if accion == "revisar":
        ruta = ruta or elegir_archivo(False)
        if not ruta:
            return {}
        bueno, ignorado = validar(abrir_respaldo(ruta), raiz)
        return {"ruta": ruta, "cuantos": sum(map(len, bueno.values())), "ignorado": ignorado}
    if accion == "importar":
        return importar(estado, raiz, ruta)
    if accion == "restablecer":
        return restablecer(estado, raiz)
    raise ValueError("Acción desconocida")


def prueba():
    import shutil, tempfile
    d = tempfile.mkdtemp()
    os.environ.update(XDG_CONFIG_HOME=d + "/conf", HOME=d + "/casa", LOGNAME="fulanita", USER="fulanita")
    estado, raiz = d + "/estado", d + "/ui"
    os.makedirs(raiz + "/nucleo")
    open(raiz + "/nucleo/x.qml", "w").write('Preferencias.leer("aspecto.tono", 200); Preferencias.leer("teclado." + c, "")')
    escribir(raiz + "/modulos.json", {"ajustes": True, "barra": True, "sistema": True})
    escribir(d + "/conf/escritorio/ajustes.json", {"aspecto.tono": 300, "teclado.foto": d + "/casa/SECRETO.png",
                                                     "teclado.firma": "de fulanita SECRETO", "teclado.otra": "/data/SECRETO", "teclado.destino": "SECRETO", "aspecto.antes": {"x": "SECRETO"}})
    sembrado = {"tuneles": {"nombre": "SECRETO-tunel"}, "portapapeles": {"x": "SECRETO"},
                "barra": {"fija": True, "mostrarInternet": True}, "avisos": {"modo": "discreto", "silenciadas": ["SECRETO"]},
                "grabar": {"sonido": False, "carpeta": "SECRETO", "ultima": "SECRETO", "repetir": "SECRETO", "microfono": True, "nombre": "de fulanita"},
                "aplicaciones": {"orden": "nombre", "usos": {"SECRETO": 1}, "privadas": ["SECRETO"]}}
    for n, v in sembrado.items():
        escribir(f"{estado}/{n}.json", v)
    r = hacer("exportar", estado, raiz, d + "/sale.json")
    t = open(d + "/sale.json").read()
    assert "SECRETO" not in t and "fulanita" not in t and d not in t and "microfono" not in t and "mostrarInternet" not in t, t
    assert '"aspecto.tono": 300' in t and len(r["omitidos"]) == 5
    escribir(d + "/entra.json", {MARCA: 1, "raro": 1, "ajustes": {"aspecto.tono": "rojo", "nada.x": 1, "teclado.x": "y"},
                                  "barra": {"fija": False, "espera": 99999, "mostrarInternet": True}, "modulos": {"ajustes": False, "barra": False, "bloqueo": False}})
    r = hacer("revisar", estado, raiz, d + "/entra.json")
    assert r["cuantos"] == 3 and len(r["ignorado"]) == 7, r
    r = hacer("importar", estado, raiz, d + "/entra.json")
    assert r["ajustes"]["teclado.x"] == "y" and r["ajustes"]["teclado.foto"].endswith("SECRETO.png") and "aspecto.tono" not in r["ajustes"]
    assert leer(estado + "/barra.json") == {"fija": False, "mostrarInternet": True}
    assert leer(raiz + "/modulos.json")["barra"] is False and leer(r["copia"])["ajustes"]["aspecto.tono"] == 300
    hacer("restablecer", estado, raiz)
    assert leer(estado + "/aplicaciones.json") == {"usos": {"SECRETO": 1}, "privadas": ["SECRETO"]}
    assert leer(estado + "/avisos.json") == {"silenciadas": ["SECRETO"]} and leer(raiz + "/modulos.json")["barra"] is True
    escribir(d + "/mal.json", {"otra": 1})
    try:
        hacer("importar", estado, raiz, d + "/mal.json")
        raise AssertionError("acepto otro archivo")
    except ValueError:
        pass
    shutil.rmtree(d)
    print("respaldo.py: bien")


if __name__ == "__main__":
    if sys.argv[1] == "--prueba":
        prueba()
        sys.exit()
    try:
        print(json.dumps(hacer(*sys.argv[1:])))
    except Exception as e:      # tambien lo del portal (GLib): se muestra en los ajustes
        sys.exit(str(e))
