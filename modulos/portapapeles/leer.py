# Lista el historial del portapapeles como JSON, de lo mas nuevo a lo mas viejo.
#   python3 -I leer.py <carpeta>
# `clase` decide como se muestra: imagen, enlace, color, json, svg, html, markdown, csv, codigo o texto.
# Los json llevan ademas `bonito`: el mismo, un dato por renglon. Los csv, `tabla`; los html, `limpio`.
import csv, html, json, os, re, struct, sys
from html.parser import HTMLParser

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


def es_html(t):
    return t.endswith(">") and bool(re.match(r"(<!--.*?-->\s*)*<(!doctype html|html|head|body|div|p|table|ul|ol|h[1-6]|span|section|article|main|a|b|strong|em|br|meta)\b[^>]*>", t, re.S | re.I))


class Limpio(HTMLParser):
    """Solo etiquetas de texto y sin atributos: al dibujarlo no se baja ni se ejecuta nada."""
    DEJA = set("p div br hr b strong i em u s code pre blockquote ul ol li h1 h2 h3 h4 h5 h6 table tr td th".split())
    CALLA = {"script", "style", "head", "template", "svg", "noscript", "iframe"}

    def __init__(self):
        super().__init__()
        self.sale, self.abiertas, self.callado, self.largo = [], [], [], 0

    def handle_starttag(self, tag, attrs):
        if self.largo > TOPE:
            return
        if tag in self.CALLA:
            self.callado.append(tag)
        elif tag == "body":
            self.callado.clear()        # un <head> sin cerrar
        elif self.callado:
            return
        elif tag == "img":
            self.handle_data("[imagen" + (": " + a if (a := dict(attrs).get("alt")) else "") + "]")
        elif tag in self.DEJA or tag == "a":
            tag = "b" if tag == "a" else tag        # Qt pinta los enlaces de azul oscuro, ilegible aqui
            self.sale.append(f"<{tag}>")
            if tag not in ("br", "hr"):
                self.abiertas.append(tag)

    def handle_endtag(self, tag):
        if tag in self.callado:
            self.callado = self.callado[:self.callado.index(tag)]
            return
        tag = "b" if tag == "a" else tag
        if self.callado or tag not in self.abiertas:
            return
        while (t := self.abiertas.pop()) != tag:
            self.sale.append(f"</{t}>")
        self.sale.append(f"</{tag}>")

    def handle_data(self, d):
        if not self.callado and self.largo <= TOPE:
            self.largo += len(d)
            self.sale.append(html.escape(d))


def limpiar(t):
    p = Limpio()
    p.feed(t[:2_000_000])
    p.close()
    return "".join(p.sale) + "".join(f"</{x}>" for x in reversed(p.abiertas))


def leer_csv(t):
    """Las filas, si parece una tabla: todas con las mismas columnas. None si no."""
    if len(t) > 2_000_000 or "\n" not in t:
        return None
    for d in "\t;,":
        if d not in t[:t.index("\n")]:
            continue
        try:
            filas = [f for f in csv.reader(t.splitlines(True), delimiter=d, strict=True) if f]
        except csv.Error:
            continue
        n = len(filas[0]) if filas else 0
        if len(filas) < 2 or n < 2 or any(len(f) != n for f in filas):
            continue
        # Prosa o codigo: coma y espacio, pocas comas, o renglones que terminan en ";".
        if d == "," and (n == 2 and len(filas) < 3 or t.count(", ") * 2 > t.count(",")) or d != "\t" and not any(f[-1].strip() for f in filas):
            continue
        return filas
    return None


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
    if es_html(t):
        return "html"
    if es_markdown(t):
        return "markdown"
    if leer_csv(t):
        return "csv"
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


def extension(ruta):
    """La de la imagen, por sus primeros bytes: aqui se guardan todas como .img."""
    with open(ruta, "rb") as f:
        c = f.read(12)
    for inicio, ext in ((b"\xff\xd8", "jpg"), (b"GIF8", "gif"), (b"BM", "bmp"), (b"RIFF", "webp")):
        if c.startswith(inicio):
            return ext
    return "avif" if c[4:12] == b"ftypavif" else "png"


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
            cosa["ext"] = extension(ruta)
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
            elif cosa["clase"] == "html":
                cosa["limpio"] = limpiar(texto)
            elif cosa["clase"] == "csv":
                filas = leer_csv(texto.strip())
                cosa["tabla"] = [[x[:80] for x in f[:12]] for f in filas[:100]]
                cosa["cortado"] = len(filas) > 100 or len(filas[0]) > 12
    except FileNotFoundError:
        continue            # la borraron mientras se leia
    salida.append(cosa)
salida.sort(key=lambda c: c["cuando"], reverse=True)
print(json.dumps(salida, ensure_ascii=False))
