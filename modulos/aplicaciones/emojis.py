#!/usr/bin/env python3
# Genera emojis.json: [[emoji, nombre en espanol, palabras es+en sin acentos], ...] en el orden de Unicode.
# Fuentes: anotaciones CLDR (es, en) y emoji-test.txt, que da el orden y dice cuales son emojis.
# Las anotaciones base no traen tonos de piel ni banderas de pais.   Uso: python3 emojis.py
import json, re, unicodedata, urllib.request
from pathlib import Path

CLDR = "https://raw.githubusercontent.com/unicode-org/cldr-json/main/cldr-json/cldr-annotations-full/annotations/%s/annotations.json"
PRUEBA = "https://unicode.org/Public/emoji/latest/emoji-test.txt"

# shortcut: la letra instalada aun no dibuja los de Emoji 17; subir cuando noto-fonts-emoji los traiga.
VERSION = 16

def bajar(url):
    with urllib.request.urlopen(url, timeout=60) as r:
        return r.read().decode()

def plano(t):
    return "".join(c for c in unicodedata.normalize("NFD", t.lower()) if not unicodedata.combining(c))

es, en = (json.loads(bajar(CLDR % i))["annotations"]["annotations"] for i in ("es", "en"))
salida = []
for linea in bajar(PRUEBA).splitlines():
    m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified\s*# \S+ E(\d+)", linea)
    if not m or int(m[2]) > VERSION:
        continue
    emoji = "".join(chr(int(x, 16)) for x in m[1].split())
    clave = emoji.replace("\ufe0f", "")         # CLDR las guarda sin el selector
    if clave not in es or any("\U0001F3FB" <= c <= "\U0001F3FF" for c in emoji):
        continue
    nombre = es[clave]["tts"][0]
    textos = [t for a in (es, en) for k in ("tts", "default") for t in a.get(clave, {}).get(k, [])]
    palabras = dict.fromkeys(p for t in textos for p in re.split(r"[^\w]+", plano(t)) if p)
    salida.append([emoji, nombre, " ".join(palabras)])

assert len(salida) > 1200, len(salida)
assert salida[0][0] == "\U0001F600" and "grinning" in salida[0][2]
assert any("feliz" in p.split() for _, _, p in salida)
Path(__file__).with_name("emojis.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")) + "\n")
print(len(salida), "emojis")
