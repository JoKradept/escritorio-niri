"""Memoria, procesador y tiempo de cada aplicacion con ventanas, para la ficha del menu.

Imprime {app_id: {ram: MB, cpu: %, procesos: n, desde: segundos}}. Suma cada ventana y sus hijos.
"""
import json
import os
import subprocess
import time

PAGINA = os.sysconf("SC_PAGE_SIZE")
TICS = os.sysconf("SC_CLK_TCK")


def procesos():
    lista = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            with open(f"/proc/{pid}/stat") as f:
                # El nombre puede llevar espacios y parentesis: cortar despues del ultimo.
                campos = f.read().rpartition(")")[2].split()
            with open(f"/proc/{pid}/statm") as f:
                memoria = f.read().split()
        except OSError:
            continue
        lista[int(pid)] = {
            "padre": int(campos[1]), "tics": int(campos[11]) + int(campos[12]), "inicio": int(campos[19]),
            "ram": max(0, int(memoria[1]) - int(memoria[2])) * PAGINA,     # sin lo compartido
        }
    return lista


def main():
    ventanas = json.loads(subprocess.run(["niri", "msg", "--json", "windows"], capture_output=True, text=True).stdout or "[]")
    antes = procesos()
    t0 = time.monotonic()
    time.sleep(0.4)
    ahora = procesos()
    pasado = time.monotonic() - t0
    hijos = {}
    for pid, p in ahora.items():
        hijos.setdefault(p["padre"], []).append(pid)
    with open("/proc/uptime") as f:
        encendida = float(f.read().split()[0])

    apps = {}
    for v in ventanas:
        if v.get("pid") in ahora:
            apps.setdefault((v.get("app_id") or "").lower(), set()).add(v["pid"])
    sale = {}
    for app, raices in apps.items():
        todos, pendientes = set(), list(raices)
        while pendientes:
            pid = pendientes.pop()
            if pid not in todos:
                todos.add(pid)
                pendientes += hijos.get(pid, [])
        tics = sum(ahora[p]["tics"] - antes[p]["tics"] for p in todos if p in antes)
        sale[app] = {
            "ram": round(sum(ahora[p]["ram"] for p in todos) / 1048576),
            "cpu": round(100 * tics / TICS / pasado / os.cpu_count(), 1),
            "procesos": len(todos),
            "desde": round(encendida - min(ahora[p]["inicio"] for p in raices) / TICS),
        }
    print(json.dumps(sale))


main()
