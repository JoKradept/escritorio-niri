#!/usr/bin/env python3
"""Lee y cambia el brillo de cada monitor.

listar PUERTO...                  imprime un JSON con el brillo de los puertos pedidos
poner TIPO REF MAXIMO VALOR       aplica un brillo de 0 a 1; sale con 0 si se aplico
"""
import json
import re
import shutil
import subprocess
import sys

# Un monitor que no responde no debe trabar la barra.
ESPERA = 8


def correr(orden):
    """Devuelve la salida del programa, o None si falla, no existe o tarda demasiado."""
    try:
        r = subprocess.run(orden, capture_output=True, text=True, timeout=ESPERA)
    except (OSError, subprocess.SubprocessError):
        return None
    if r.returncode != 0:
        return None
    return r.stdout


def mapa_ddc(salida):
    """Puerto (sin cardN-) -> bus I2C, solo de los bloques 'Display N'."""
    mapa = {}
    bus = conector = None
    es_display = False
    # El centinela final vacio cierra el ultimo bloque.
    for linea in salida.splitlines() + [""]:
        if linea.strip() == "" or not linea[0].isspace():
            if es_display and bus and conector:
                mapa[conector] = bus
            bus = conector = None
            es_display = bool(re.fullmatch(r"Display \d+", linea.strip()))
            continue
        m = re.search(r"I2C bus:\s*/dev/i2c-(\d+)", linea)
        if m:
            bus = m.group(1)
        # Versiones viejas de ddcutil escriben DRM_connector:.
        m = re.search(r"DRM[_ ]connector:\s*card\d+-(\S+)", linea)
        if m:
            conector = m.group(1)
    return mapa


def leer_backlight():
    salida = correr(["brightnessctl", "-m", "-c", "backlight"])
    if not salida:
        return None
    try:
        # nombre,clase,actual,porcentaje,maximo; solo importa el primer dispositivo
        partes = salida.strip().splitlines()[0].split(",")
        nombre, actual, maximo = partes[0], int(partes[2]), int(partes[4])
    except (IndexError, ValueError):
        return None
    if maximo <= 0:
        return None
    return {"ref": nombre, "valor": round(actual / maximo, 2), "maximo": maximo}


def leer_ddc(bus):
    m = re.search(r"VCP 10 C (\d+) (\d+)", correr(["ddcutil", "getvcp", "10", "--bus", bus, "--brief"]) or "")
    if not m:
        return None
    actual, maximo = int(m.group(1)), int(m.group(2))
    if maximo <= 0:
        return None
    return {"ref": bus, "valor": round(actual / maximo, 2), "maximo": maximo}


def listar(puertos):
    monitores = []
    ddc = None  # ddcutil detect solo corre si hay algun externo que mirar
    for puerto in puertos:
        if puerto.startswith("eDP"):
            m = leer_backlight()
            if m:
                monitores.append({"puerto": puerto, "tipo": "laptop", **m})
            continue
        if shutil.which("ddcutil") is None:
            continue
        if ddc is None:
            ddc = mapa_ddc(correr(["ddcutil", "detect", "--brief"]) or "")
        bus = ddc.get(puerto)
        if bus is None:
            continue
        m = leer_ddc(bus)
        if m:
            monitores.append({"puerto": puerto, "tipo": "ddc", **m})
    return {"ddcutil": shutil.which("ddcutil") is not None, "monitores": monitores}


def poner(tipo, ref, maximo, valor):
    try:
        maximo = int(maximo)
        valor = min(1.0, max(0.01, float(valor)))
    except ValueError:
        return 1
    if maximo <= 0:
        return 1
    n = max(1, round(valor * maximo))
    if tipo == "laptop":
        orden = ["brightnessctl", "-q", "-d", ref, "set", str(n)]
    elif tipo == "ddc":
        orden = ["ddcutil", "setvcp", "10", str(n), "--bus", ref, "--noverify"]
    else:
        return 1
    return 0 if correr(orden) is not None else 1


def main(argv):
    if len(argv) >= 2 and argv[1] == "listar":
        print(json.dumps(listar(argv[2:])))
        return 0
    if len(argv) == 6 and argv[1] == "poner":
        return poner(*argv[2:6])
    print("uso: brillo.py listar PUERTO... | poner TIPO REF MAXIMO VALOR", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
