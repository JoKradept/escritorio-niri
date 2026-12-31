#!/usr/bin/env python3
"""Pregunta que imagen usar de fondo con la ventana de archivos del sistema. Imprime la ruta; sale con 1 si se cancela."""
import os, sys
from gi.repository import GLib
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../nucleo"))
from archivo import elegir

ruta = elegir("OpenFile", "Elegir fondo", {"filters": GLib.Variant("a(sa(us))", [("Imágenes", [(1, "image/*")])])})
if not ruta:
    sys.exit(1)
print(ruta)
