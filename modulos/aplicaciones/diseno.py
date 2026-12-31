#!/usr/bin/env python3
"""Pregunta los fondos o la cancion del diseño de una aplicacion. diseno.py fondos|cancion
Imprime un arreglo JSON de rutas. Sale con 1 si se cancela y con 2 si ninguna sirve."""
import json, os, sys
from gi.repository import GLib
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../nucleo"))
from archivo import elegir_varios

# Lo que leen Qt sin paquetes extra y pw-play.
TIPOS = {"fondos": ("Imágenes y GIF", "png jpg jpeg gif svg bmp"), "cancion": ("Canciones", "mp3 flac ogg opus wav")}


def sirven(que, rutas):
    return [r for r in rutas if r.rsplit(".", 1)[-1].lower() in TIPOS[que][1].split()]


if __name__ == "__main__":
    if sys.argv[1:] == ["--prueba"]:
        assert sirven("fondos", ["/a/x.PNG", "/a/y.mp4", "/a/z.gif", "/a/png/w"]) == ["/a/x.PNG", "/a/z.gif"]
        assert sirven("cancion", ["/a/b.mp3", "/a/b.m4a"]) == ["/a/b.mp3"]
        sys.exit(print("bien"))
    que = sys.argv[1]
    nombre, tipos = TIPOS[que]
    rutas = elegir_varios("OpenFile", "Elegir fondos" if que == "fondos" else "Elegir canción", {
        "multiple": GLib.Variant("b", que == "fondos"),
        "filters": GLib.Variant("a(sa(us))", [(nombre, [(0, "*." + t) for t in tipos.split()])])})
    if not rutas:
        sys.exit(1)
    buenas = sirven(que, rutas)
    if not buenas:
        sys.exit(2)
    print(json.dumps(buenas))
