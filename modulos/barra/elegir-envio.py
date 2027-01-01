#!/usr/bin/env python3
"""Pregunta que archivos mandar al telefono con la ventana de archivos del sistema. Imprime sus direcciones, una por linea."""
import os, sys
from pathlib import Path
from gi.repository import GLib
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../nucleo"))
from archivo import elegir_varios

for ruta in elegir_varios("OpenFile", "Enviar al teléfono", {"multiple": GLib.Variant("b", True)}):
    print(Path(ruta).as_uri())
