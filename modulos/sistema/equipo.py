#!/usr/bin/env python3
"""Datos del equipo para "Acerca de" (sin usuario ni nombre del equipo). Imprime JSON; el argumento es el pid de la UI."""
import json, os, re, shutil, subprocess, sys


def sale(*orden):
    try:
        return subprocess.run(orden, capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def lee(ruta):
    try:
        with open(ruta) as f:
            return f.read()
    except OSError:
        return ""


def busca(patron, texto):
    m = re.search(patron, texto, re.M)
    return m.group(1).strip() if m else ""


qt = busca(r"\.so\.(\d+\.\d+\.\d+)", os.path.realpath("/usr/lib/libQt6Core.so.6"))
kib = busca(r"^MemTotal:\s+(\d+)", lee("/proc/meminfo"))
graficas = [re.sub(r" \(rev \w+\)$", "", l.split(": ", 1)[1]) for l in sale("lspci").splitlines()
            if re.search(r"VGA|3D controller|Display controller", l)] if shutil.which("lspci") else []
# Quickshell lo avisa al arrancar.
viejo = busca(r"built against Qt (\d[\d.]*\d)", sale("qs", "log", "--pid", sys.argv[1]))
datos = [
    ("Distribución", busca(r'^PRETTY_NAME="?([^"\n]*)', lee("/etc/os-release"))),
    ("Kernel", os.uname().release),
    ("niri", busca(r"niri (\S+)", sale("/usr/bin/env", "niri", "--version"))),
    ("Quickshell", busca(r"Quickshell ([\d.]+)", sale("qs", "--version"))),
    ("Qt", qt),
    ("Procesador", busca(r"^model name\s*:(.*)$", lee("/proc/cpuinfo"))),
    ("Gráficas", "\n".join(graficas)),
    ("Memoria", f"{int(kib) / 1048576:.1f} GiB" if kib else ""),
    ("Equipo", " ".join(x for x in (lee("/sys/class/dmi/id/sys_vendor").strip(), lee("/sys/class/dmi/id/product_name").strip()) if x)),
]
print(json.dumps({"datos": [{"nombre": n, "valor": v} for n, v in datos if v], "qtViejo": viejo}))
