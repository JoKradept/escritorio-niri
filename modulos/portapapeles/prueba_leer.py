# python3 prueba_leer.py: que clase da leer.py a cada texto.
import json, os, subprocess, sys, tempfile

CASOS = {
    "json": ['{"a": 1.0, "b": [], "c": {"d": [1, null]}, "e": "x: {,}\\" y"}', '[1, 2]', '[{"a": 1e5}]'],
    "svg": ['<svg xmlns="http://www.w3.org/2000/svg"><rect/></svg>', '<?xml version="1.0"?>\n<!-- hola -->\n<svg viewBox="0 0 1 1">\n</svg>\n'],
    "markdown": ["# Titulo\n\nUn parrafo\n\n- uno\n- dos", "## Notas\n- **uno**\n- dos", "Mira [esto](https://a.mx) y `aquello`",
                 "```js\nlet a = 1;\nlet b = 2;\n```\n**ojo**", "| a | b |\n|---|---|\n| 1 | **2** |", "- [ ] pan\n- [x] leche"],
    "codigo": ["#!/bin/bash\n## aviso\n# otro\necho hola\ncd /tmp", "int a = 1;\nint b = 2;", "# suma\ndef f(a, b):\n    return a + b", "import QtQuick\n\nItem {\n    width: 1\n}"],
    "texto": ["Compra: leche, huevos", "- pan\n- leche", "# comentario\nlista:\n  - a\n  - b", "vale **mucho**", "~/notas/casa", "55 1234 5678", "tarea #3 lista", "[pendiente]", "un <svg> suelto", "hola, que tal\nbien, gracias\ny tu, como vas", "pan, leche\nsal, agua"],
    "csv": ["a,b,c\n1,2,3", 'nombre;nota\n"Ana; P";9\nLuis;8', "x\ty\n1\t2", 'id,texto\n1,"dos\nrenglones"\n2,b'],
    "html": ['<!DOCTYPE html><html><head><style>p{}</style><title>x</title></head><body><p onclick="m()">Hola <a href="https://a.mx">ahi</a><img src="https://a.mx/i.png" alt="foto"><script>mal()</script></body></html>',
             "<div><b>uno</b> &lt;i&gt; dos</div>"],
    "enlace": ["https://a.mx/b#c"],
    "color": ["#ff66ab"],
}
with tempfile.TemporaryDirectory() as d:
    esperado = {}
    for clase, textos in CASOS.items():
        for i, t in enumerate(textos):
            esperado[f"{clase}{i}.txt"] = clase
            open(os.path.join(d, f"{clase}{i}.txt"), "w").write(t)
    esperado["copiado.img"], esperado["foto.img"], esperado["foto2.img"] = "svg", "imagen", "imagen"
    open(os.path.join(d, "copiado.img"), "w").write(CASOS["svg"][1])
    open(os.path.join(d, "foto.img"), "wb").write(b"\x89PNG\r\n\x1a\n" + bytes(16))
    open(os.path.join(d, "foto2.img"), "wb").write(b"\xff\xd8\xff" + bytes(16))
    leer = os.path.join(os.path.dirname(os.path.abspath(__file__)), "leer.py")
    for c in json.loads(subprocess.check_output([sys.executable, "-I", leer, d])):
        assert c["clase"] == esperado[c["clave"]], (c["clase"], esperado[c["clave"]], c["texto"])
        assert c.get("ext") == {"foto.img": "png", "foto2.img": "jpg"}.get(c["clave"]), c["clave"]
        if c["clase"] == "json":
            assert json.loads(c["bonito"]) == json.loads(c["texto"]), c["bonito"]
        if c["clave"] == "html0.txt":
            assert c["limpio"] == "<p>Hola <b>ahi</b>[imagen: foto]</p>", c["limpio"]
        if c["clave"] == "html1.txt":
            assert c["limpio"] == "<div><b>uno</b> &lt;i&gt; dos</div>", c["limpio"]
        if c["clave"] == "csv1.txt":
            assert c["tabla"] == [["nombre", "nota"], ["Ana; P", "9"], ["Luis", "8"]], c["tabla"]
        if c["clave"] == "json0.txt":
            assert c["bonito"] == """{
  "a": 1.0,
  "b": [],
  "c": {
    "d": [
      1,
      null
    ]
  },
  "e": "x: {,}\\" y"
}""", c["bonito"]
print("bien:", len(esperado))
