# Lista el historial del portapapeles como JSON, de lo mas nuevo a lo mas viejo.
#   python3 -I leer.py <carpeta>
# `clase` decide como se muestra: imagen, enlace, color, json, svg, markdown, codigo o texto.
# Los json llevan ademas `bonito`: el mismo, un dato por renglon.
import json, os, re, struct, sys

carpeta = sys.argv[1]
TOPE = 6000     # lo que se lee de cada texto: alcanza para buscar y para la vista previa


# Lo que delata un Markdown. Un `# titulo` o una lista solos no bastan: tambien son comentarios y YAML.
FUERTES = [r"^```", r"(?<!!)\[[^\]\n]+\]\((https?://|/|\.|#)[^)\s]*\)", r"!\[[^\]\n]*\]\([^)\s]+\)", r"\*\*[^*\s][^*\n]*\*\*",
           r"^\|?\s*:?-{3,}:?\s*\|[\s:|-]*$", r"^#{2,6} \S", r"^# \S.*\n\s*\n", r"^\s*[-*] \[[ xX]\] "]
DEBILES = [r"^# \S", r"^\s*[-*+] \S", r"^\s*\d+\. \S", r"^> \S", r"`[^`\n]+`"]


def es_markdown(t):
    if t.startswith("#!"):
        return False
    f, d = (sum(bool(re.search(p, t, re.M)) for p in ps) for ps in (FUERTES, DEBILES))
    return f >= 2 or f == 1 and d >= 1


def ordenar(t):
    """El JSON con sangria, pieza por pieza: asi no cambian los numeros ni se pierden claves repetidas."""
    piezas = re.findall(r'"(?:[^"\\]|\\.)*"|[{}\[\],:]|[^\s{}\[\],:"]+', t)
    sale, hondo = [], 0
    for i, p in enumerate(piezas):
        if p in "{[":
            hondo += 1
            sale.append(p if piezas[i + 1] in "}]" else p + "\n" + "  " * hondo)
        elif p in "}]":
            hondo -= 1
            sale.append(p if piezas[i - 1] in "{[" else "\n" + "  " * hondo + p)
        else:
            sale.append(",\n" + "  " * hondo if p == "," else ": " if p == ":" else p)
    return "".join(sale)


def es_json(t):
    if len(t) > 500_000 or t[:1] + t[-1:] not in ("{}", "[]"):
        return False
    try:
        json.loads(t)
    except (ValueError, RecursionError):
        return False
    return True


def es_svg(t):
    return bool(re.match(r"(<\?xml[^>]*>|<!--.*?-->|<!DOCTYPE[^>]*>|\s)*<svg[\s>]", t, re.S)) and t.endswith("</svg>")


def svg_en_imagen(ruta, bytes_):
    """Un SVG suele copiarse como imagen, pero es texto: asi tambien se puede ver su codigo."""
    if bytes_ > 2_000_000:
        return False
    with open(ruta, "rb") as f:
        inicio = f.read(64)
        return inicio.lstrip()[:1] == b"<" and es_svg((inicio + f.read()).decode("utf-8", "replace").strip())


def clase(t):
    t = t.strip()
    if re.fullmatch(r"(https?|ftp)://\S+", t):
        return "enlace"
    if re.fullmatch(r"#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})", t):
        return "color"
    if es_json(t):
        return "json"
    if es_svg(t):
        return "svg"
    if es_markdown(t):
        return "markdown"
    renglones = [r for r in t.split("\n") if r.strip()]
    senas = sum(bool(re.search(r"[;{}]\s*$|^\s*(import|from|def|class|function|const|let|var|if|for|while|return|#include|#!|sudo|cd|git|do|done|fi|echo|<\w+)\b|=>|\$\(|&&|\w\(.*\)\s*:?$", r)) for r in renglones)
    if senas and senas >= len(renglones) * 0.4:
        return "codigo"
    return "texto"


def medidas(ruta):
    with open(ruta, "rb") as f:
        c = f.read(24)
    if c[:8] == b"\x89PNG\r\n\x1a\n" and len(c) == 24:
        return list(struct.unpack(">II", c[16:24]))
    return [0, 0]


salida = []
try:
    nombres = [n for n in os.listdir(carpeta) if not n.startswith(".")]
except FileNotFoundError:
    nombres = []
for n in nombres:
    ruta = os.path.join(carpeta, n)
    try:
        s = os.stat(ruta)
        cosa = {"clave": n, "archivo": ruta, "cuando": int(s.st_mtime * 1000), "bytes": s.st_size, "tipo": "texto", "texto": "", "lineas": 0}
        if n.endswith(".img") and not svg_en_imagen(ruta, s.st_size):
            cosa["tipo"] = cosa["clase"] = "imagen"
            cosa["medidas"] = medidas(ruta)
        else:
            with open(ruta, "rb") as f:
                crudo = f.read()
            texto = crudo.decode("utf-8", "replace")
            cosa["texto"] = texto[:TOPE]
            cosa["letras"] = len(texto)
            cosa["cortado"] = len(texto) > TOPE
            cosa["lineas"] = texto.rstrip("\n").count("\n") + 1
            cosa["clase"] = clase(texto)
            if cosa["clase"] == "json":
                cosa["bonito"] = ordenar(texto)[:TOPE]
    except FileNotFoundError:
        continue            # la borraron mientras se leia
    salida.append(cosa)
salida.sort(key=lambda c: c["cuando"], reverse=True)
print(json.dumps(salida, ensure_ascii=False))
