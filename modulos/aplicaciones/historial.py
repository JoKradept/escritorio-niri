"""Historial del equipo para las graficas de Procesos: corre siempre, aunque el menu este cerrado.

    historial.py ARCHIVO
Mide cada 5 s y junta de a cuatro: una barra cada 20 s, las ultimas 30 (10 minutos). La ultima barra
es la que se esta llenando. ARCHIVO va en XDG_RUNTIME_DIR (memoria, no disco) y se retoma al reiniciar la UI.
"""
import json
import os
import subprocess
import sys
import threading
import time

ARCHIVO = sys.argv[1]
CADA, POR_BARRA, BARRAS = 5, 4, 30
LARGO = CADA * POR_BARRA
SERIES = ("cpu", "ram", "gpu", "baja", "sube", "lee", "escribe")
gpu = {"uso": 0.0}


def leer(ruta):
    with open(ruta) as f:
        return f.read()


def cpu():
    c = [int(x) for x in leer("/proc/stat").split("\n", 1)[0].split()[1:9]]
    return sum(c) - c[3] - c[4], sum(c)


def ram():
    m = {l.split(":")[0]: int(l.split()[1]) for l in leer("/proc/meminfo").splitlines()[:3]}
    return 1 - m["MemAvailable"] / m["MemTotal"]


def red():
    # Solo las tarjetas de verdad, como en procesos.py.
    baja = sube = 0
    for l in leer("/proc/net/dev").splitlines()[2:]:
        n, _, d = l.partition(":")
        if os.path.exists(f"/sys/class/net/{n.strip()}/device"):
            d = d.split()
            baja, sube = baja + int(d[0]), sube + int(d[8])
    return baja, sube


def disco():
    """Bytes leidos y escritos por los discos de verdad (sin zram, LVM ni particiones: contarian doble)."""
    lee = escribe = 0
    for l in leer("/proc/diskstats").splitlines():
        c = l.split()
        if os.path.exists(f"/sys/block/{c[2]}/device"):
            lee, escribe = lee + int(c[5]) * 512, escribe + int(c[9]) * 512
    return lee, escribe


def nvidia():
    # Uno solo que se queda corriendo: arrancarlo en cada muestra cuesta mas. setpriv: que no quede suelto.
    try:
        p = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits",
                              "-l", str(CADA)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    except OSError:
        return
    for l in p.stdout:
        try:
            gpu["uso"] = float(l) / 100
        except ValueError:
            pass
    gpu["uso"] = 0.0


def retomar(turno):
    """Las barras guardadas, corridas lo que paso desde entonces (los huecos quedan en cero)."""
    try:
        v = json.loads(leer(ARCHIVO))
        faltan = turno - v["turno"]
        if faltan >= 0 and all(len(v[s]) == BARRAS for s in SERIES):
            return {s: (v[s] + [0] * faltan)[-BARRAS:] for s in SERIES}
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return {s: [0] * BARRAS for s in SERIES}


# hilo principal: PR_SET_PDEATHSIG cuenta al hilo que lanzo el proceso, asi que nvidia va en uno que no termina.
threading.Thread(target=nvidia, daemon=True).start()
turno = int(time.time() // LARGO)
barras, junta = retomar(turno), {s: [] for s in SERIES}
cpu0, red0, disco0, t0 = cpu(), red(), disco(), time.monotonic()
while True:
    time.sleep(CADA)
    cpu1, red1, disco1, t1 = cpu(), red(), disco(), time.monotonic()
    nuevo = int(time.time() // LARGO)
    if nuevo != turno:
        # Tras suspender puede haber saltado mucho; si el reloj se atraso, solo una.
        n = max(1, min(BARRAS, nuevo - turno))
        barras = {s: (barras[s] + [0] * n)[-BARRAS:] for s in SERIES}
        turno, junta = nuevo, {s: [] for s in SERIES}
    dt, pasado = cpu1[1] - cpu0[1], t1 - t0
    muestra = {"cpu": (cpu1[0] - cpu0[0]) / dt if dt else 0, "ram": ram(), "gpu": gpu["uso"],
               "baja": max(0, red1[0] - red0[0]) / pasado, "sube": max(0, red1[1] - red0[1]) / pasado,
               "lee": max(0, disco1[0] - disco0[0]) / pasado, "escribe": max(0, disco1[1] - disco0[1]) / pasado}
    for s in SERIES:
        junta[s].append(muestra[s])
        barras[s][-1] = round(sum(junta[s]) / len(junta[s]), 4)
    with open(ARCHIVO + ".nuevo", "w") as f:
        json.dump({"turno": turno, "largo": LARGO, **barras}, f)
    os.replace(ARCHIVO + ".nuevo", ARCHIVO)
    cpu0, red0, disco0, t0 = cpu1, red1, disco1, t1
