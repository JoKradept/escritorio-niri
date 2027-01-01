"""Monitor del equipo para la pestana Procesos del menu (como btop).

Sin argumentos: imprime una linea JSON cada 2 s con el equipo, las aplicaciones y los procesos.
    procesos.py term|kill PID:INICIO ...    manda la senal; el inicio evita matar a otro con el mismo PID.
"""
import json
import os
import pwd
import signal
import subprocess
import sys
import threading
import time

PAGINA = os.sysconf("SC_PAGE_SIZE")
TICS = os.sysconf("SC_CLK_TCK")
NUCLEOS = os.cpu_count()
YO = os.getuid()
CADA = 2
# Sin estos se cae la sesion: ni se ofrecen ni se terminan.
INTOCABLES = {"systemd", "(sd-pam)", "niri", "niri-session", "dbus-daemon", "dbus-broker", "dbus-broker-launch", "dbus-broker-lau",
              "qs", "quickshell", ".quickshell-wra", "greetd", "login", "sddm", "sddm-helper", "pipewire", "pipewire-pulse", "wireplumber",
              "Xwayland", "xwayland-satellite", "xwayland-satell"}
usuarios = {}
comandos = {}       # (pid, inicio) -> comando


def leer(ruta):
    with open(ruta, "rb") as f:
        return f.read().decode(errors="replace")


def estado(pid):
    t = leer(f"/proc/{pid}/stat")
    # El nombre puede llevar espacios y parentesis: cortar en el ultimo.
    antes, _, resto = t.rpartition(")")
    return antes.partition("(")[2], resto.split()


def usuario(uid):
    if uid not in usuarios:
        try:
            usuarios[uid] = pwd.getpwuid(uid).pw_name
        except KeyError:
            usuarios[uid] = str(uid)
    return usuarios[uid]


def procesos():
    lista = {}
    for pid in map(int, filter(str.isdigit, os.listdir("/proc"))):
        try:
            nombre, c = estado(pid)
            if pid == 2 or c[1] == "2":     # hilos del kernel
                continue
            m = leer(f"/proc/{pid}/statm").split()
            uid = os.stat(f"/proc/{pid}").st_uid
            clave = (pid, int(c[19]))
            if clave not in comandos:
                comandos[clave] = leer(f"/proc/{pid}/cmdline").replace("\0", " ").strip()[:240] or nombre
        except OSError:
            continue
        lista[pid] = {"nombre": nombre, "padre": int(c[1]), "tics": int(c[11]) + int(c[12]), "inicio": clave[1], "uid": uid,
                      "ram": max(0, int(m[1]) - int(m[2])) * PAGINA / 1048576, "comando": comandos[clave]}
    vivos = {(p, d["inicio"]) for p, d in lista.items()}
    for k in [k for k in comandos if k not in vivos]:
        del comandos[k]
    return lista


def puede(p):
    return p["uid"] == YO and p["nombre"] not in INTOCABLES


def temperatura():
    for h in os.listdir("/sys/class/hwmon"):
        try:
            if leer(f"/sys/class/hwmon/{h}/name").strip() in ("k10temp", "coretemp", "zenpower"):
                return round(int(leer(f"/sys/class/hwmon/{h}/temp1_input")) / 1000)
        except OSError:
            pass
    return None


def cpu():
    c = [int(x) for x in leer("/proc/stat").split("\n", 1)[0].split()[1:9]]
    return sum(c) - c[3] - c[4], sum(c)


def red():
    baja = sube = 0
    for l in leer("/proc/net/dev").splitlines()[2:]:
        n, _, d = l.partition(":")
        # Solo las tarjetas de verdad: lo que pasa por una VPN o un puente ya cuenta en ellas.
        if os.path.exists(f"/sys/class/net/{n.strip()}/device"):
            d = d.split()
            baja += int(d[0])
            sube += int(d[8])
    return baja, sube


def disco():
    """Bytes leidos y escritos por los discos de verdad (sin zram, LVM ni particiones: contarian doble)."""
    lee = escribe = 0
    for l in leer("/proc/diskstats").splitlines():
        c = l.split()
        if os.path.exists(f"/sys/block/{c[2]}/device"):
            lee, escribe = lee + int(c[5]) * 512, escribe + int(c[9]) * 512
    return lee, escribe


def espacio():
    s = os.statvfs("/")
    return {"usado": (s.f_blocks - s.f_bfree) * s.f_frsize, "libre": s.f_bavail * s.f_frsize, "total": s.f_blocks * s.f_frsize}


grafica = {}


def nvidia():
    try:
        p = subprocess.Popen(["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total",
                              "--format=csv,noheader,nounits", "-l", str(CADA)], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    except OSError:
        return
    grafica["proceso"] = p
    for l in p.stdout:
        try:
            u, t, m, total = (float(x) for x in l.split(","))
        except ValueError:
            continue
        grafica["datos"] = {"uso": u / 100, "temp": round(t), "vram": m, "vramTotal": total}
    grafica.pop("datos", None)


def primera():
    """La lectura que dejo historial.py hace menos de 20 s, y cuanto esperar a la segunda. Sin ella, una nueva y medio segundo."""
    try:
        v = json.loads(leer(os.path.join(os.environ["XDG_RUNTIME_DIR"], "escritorio-lectura.json")))
        if 0.5 <= time.monotonic() - v["t"] <= 60:
            return ({int(p): {"tics": t, "inicio": i} for p, (t, i) in v["tics"].items()}, v["cpu"], v["red"], v["disco"], v["t"]), 0
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return (procesos(), cpu(), red(), disco(), time.monotonic()), 0.5


def vigilar():
    threading.Thread(target=nvidia, daemon=True).start()
    (antes, cpu0, red0, disco0, t0), espera = primera()
    suave, siguientes = {}, [1]         # la segunda muestra, pronto: trae la grafica y el uso de ahora
    while True:
        time.sleep(espera)
        espera = siguientes.pop() if siguientes else CADA
        ahora, cpu1, red1, disco1, t1 = procesos(), cpu(), red(), disco(), time.monotonic()
        pasado = t1 - t0
        encendida = float(leer("/proc/uptime").split()[0])
        try:
            r = subprocess.run(["niri", "msg", "--json", "windows"], capture_output=True, text=True, timeout=2)
            ventanas = {v["pid"]: v.get("app_id") or "" for v in json.loads(r.stdout or "[]") if v.get("pid")}
        except (OSError, ValueError, subprocess.TimeoutExpired):
            ventanas = {}
        nuevo = {}
        for pid, p in ahora.items():
            a = antes.get(pid)
            # Si no estaba en la lectura anterior, nacio despues: todo lo suyo es de este rato.
            v = 100 * (p["tics"] - (a["tics"] if a and a["inicio"] == p["inicio"] else 0)) / TICS / pasado / NUCLEOS
            k = (pid, p["inicio"])
            # Suavizado: que la lista no baile a cada muestra.
            nuevo[k] = p["cpu"] = v if k not in suave else 0.5 * suave[k] + 0.5 * v
        suave = nuevo

        grupos, sueltos = {}, []
        for pid, p in ahora.items():
            # De quien es: la ventana mas cercana hacia arriba; si no hay, se junta por nombre.
            q, pasos = pid, 0
            while q in ahora and q not in ventanas and pasos < 40:
                q, pasos = ahora[q]["padre"], pasos + 1
            app = ventanas[q] if q in ventanas and q in ahora else ""
            clave = "v:" + app.lower() if app else "n:" + p["nombre"]
            g = grupos.setdefault(clave, {"id": clave, "app": app, "nombre": app or p["nombre"], "cpu": 0, "ram": 0, "n": 0, "desde": 0,
                                          "usuario": usuario(p["uid"]), "comando": p["comando"], "puede": True, "raices": [], "todos": []})
            desde = max(0, round(encendida - p["inicio"] / TICS))
            marca = f"{pid}:{p['inicio']}"
            g["cpu"] += p["cpu"]
            g["ram"] += p["ram"]
            g["n"] += 1
            if desde >= g["desde"]:
                g["desde"] = desde
            g["puede"] = g["puede"] and puede(p)
            g["todos"].append(marca)
            if not app or pid in ventanas:
                g["raices"].append(marca)
                g["comando"] = p["comando"]
            sueltos.append({"id": marca, "de": clave, "app": app if pid in ventanas else "", "nombre": p["nombre"], "pid": pid, "cpu": round(p["cpu"], 1),
                            "ram": round(p["ram"]), "n": 1, "desde": desde, "usuario": usuario(p["uid"]), "comando": p["comando"],
                            "puede": puede(p), "raices": [marca], "todos": [marca]})
        for g in grupos.values():
            g["cpu"], g["ram"] = round(g["cpu"], 1), round(g["ram"])

        m = {l.split(":")[0]: int(l.split()[1]) / 1024 for l in leer("/proc/meminfo").splitlines()}
        dt = cpu1[1] - cpu0[1]
        print(json.dumps({
            "cpu": (cpu1[0] - cpu0[0]) / dt if dt else 0, "temp": temperatura(),
            "ram": m["MemTotal"] - m["MemAvailable"], "ramTotal": m["MemTotal"],
            "gpu": grafica.get("datos"),
            "baja": max(0, red1[0] - red0[0]) / pasado, "sube": max(0, red1[1] - red0[1]) / pasado,
            "lee": max(0, disco1[0] - disco0[0]) / pasado, "escribe": max(0, disco1[1] - disco0[1]) / pasado, "espacio": espacio(),
            "apps": list(grupos.values()), "procesos": sueltos,
        }), flush=True)
        antes, cpu0, red0, disco0, t0 = ahora, cpu1, red1, disco1, t1


def terminar(cual, marcas):
    for x in marcas:
        pid, inicio = map(int, x.split(":"))
        try:
            # Con pidfd la senal va a ese proceso y no a otro que tome su PID.
            fd = os.pidfd_open(pid)
            nombre, c = estado(pid)
            if int(c[19]) == inicio and nombre not in INTOCABLES and os.stat(f"/proc/{pid}").st_uid == YO:
                signal.pidfd_send_signal(fd, cual)
            os.close(fd)
        except OSError:
            pass


if len(sys.argv) > 1:
    terminar({"term": signal.SIGTERM, "kill": signal.SIGKILL}[sys.argv[1]], sys.argv[2:])
else:
    signal.signal(signal.SIGTERM, lambda *a: sys.exit(0))
    try:
        vigilar()
    except (BrokenPipeError, KeyboardInterrupt):
        pass
    finally:
        if "proceso" in grafica:
            grafica["proceso"].terminate()
