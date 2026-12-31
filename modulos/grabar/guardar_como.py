#!/usr/bin/env python3
"""Pregunta donde guardar con la ventana de archivos del sistema: guardar_como.py <carpeta> <nombre>.
Imprime la ruta elegida; sale con 1 si se cancela."""
import os, sys
from gi.repository import GLib
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../nucleo"))
from archivo import elegir

carpeta, nombre = sys.argv[1:]
while not os.path.isdir(carpeta):
    carpeta = os.path.dirname(carpeta) or "/"
ruta = elegir("SaveFile", "Guardar captura", {"current_name": GLib.Variant("s", nombre),
                                              "current_folder": GLib.Variant("ay", os.fsencode(carpeta) + b"\0")})
if not ruta:
    sys.exit(1)
print(ruta)
