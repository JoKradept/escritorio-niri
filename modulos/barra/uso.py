#!/usr/bin/env python3
"""Mayusculas y numeros (las luces del teclado) y que programas tienen abierta una camara. No abre la camara.

  uso.py [teclas] [camara]     un renglon JSON cada vez que algo cambia: {"mayus", "num", "camara": ["firefox"]}
  uso.py --prueba
"""
import ctypes, glob, json, os, re, select, sys, time

LUCES = os.environ.get("ESCRITORIO_LUCES", "/sys/class/leds")
CAMARAS = os.environ.get("ESCRITORIO_CAMARAS", "/dev")
ABRE, CIERRA, NACE = 0x20, 0x08 | 0x10, 0x100      # inotify


class Luces:
    """Las luces no avisan: se leen cada 300 ms, con los archivos ya abiertos."""
    def __init__(self): self.fds, self.cuando = {}, -99
    def abrir(self):
        for fd in sum(self.fds.values(), []): os.close(fd)
        self.fds = {n: [os.open(f, os.O_RDONLY) for f in glob.glob(f"{LUCES}/*::{n}lock/brightness")] for n in ("caps", "num")}
        self.cuando = time.monotonic()
    def leer(self):
        if time.monotonic() - self.cuando > 10: self.abrir()        # otro teclado
        try: return [any(os.pread(fd, 4, 0).strip() not in (b"", b"0") for fd in self.fds[n]) for n in ("caps", "num")]
        except OSError:
            self.cuando = -99       # se desconecto
            return None


def quienes():
    """Nombres de los programas del usuario que tienen abierta una camara."""
    r = set()
    for d in glob.glob("/proc/[0-9]*/fd"):
        try:
            if any(re.fullmatch(re.escape(CAMARAS) + r"/video\d+", os.readlink(f"{d}/{f}")) for f in os.listdir(d)):
                r.add(open(f"{d[:-3]}/comm").read().strip())
        except OSError: pass
    return sorted(r - {"wireplumber"})      # solo las enumera


def main(que):
    teclas, camara = "teclas" in que, "camara" in que
    luces, ve = Luces(), select.poll()
    d = {"mayus": False, "num": False, "camara": []}
    libc, oye, mirar = ctypes.CDLL(None), -1, None
    def vigilar():
        for v in glob.glob(f"{CAMARAS}/video*"): libc.inotify_add_watch(oye, v.encode(), ABRE | CIERRA)
    if camara:
        oye = libc.inotify_init1(os.O_CLOEXEC)
        libc.inotify_add_watch(oye, CAMARAS.encode(), NACE)
        vigilar()
        ve.register(oye, select.POLLIN)
        mirar = 0
    dicho = None
    while True:
        ahora = time.monotonic()
        if teclas and (l := luces.leer()): d["mayus"], d["num"] = l
        if mirar is not None and ahora >= mirar: d["camara"], mirar = quienes(), None
        if mirar is None and (s := json.dumps(d)) != dicho:
            print(s, flush=True)
            dicho = s
        espera = [300] if teclas else []
        if mirar is not None: espera.append(max(0, (mirar - ahora) * 1000) + 1)
        for fd, _ in ve.poll(min(espera) if espera else None):
            if b"video" in os.read(fd, 65536): vigilar()
            # Al abrir una app algunas solo preguntan que camaras hay: se mira cuando ya paso.
            if mirar is None: mirar = time.monotonic() + 0.6


def prueba():
    import subprocess, tempfile
    with tempfile.TemporaryDirectory() as t:
        os.makedirs(f"{t}/a::capslock"); luz = f"{t}/a::capslock/brightness"
        open(luz, "w").write("0\n"); open(f"{t}/video0", "w").close()
        p = subprocess.Popen([sys.executable, __file__, "teclas", "camara"], stdout=subprocess.PIPE, text=True, env={**os.environ, "ESCRITORIO_LUCES": t, "ESCRITORIO_CAMARAS": t})
        lee = lambda: json.loads(p.stdout.readline())
        try:
            assert lee() == {"mayus": False, "num": False, "camara": []}
            open(luz, "w").write("1\n"); assert lee()["mayus"]
            s = subprocess.Popen(["sleep", "9"], stdin=open(f"{t}/video0")); assert lee()["camara"] == ["sleep"]
            s.kill(); s.wait(); assert lee()["camara"] == []
            open(f"{t}/video1", "w").close(); time.sleep(.9)
            s = subprocess.Popen(["sleep", "9"], stdin=open(f"{t}/video1")); assert lee()["camara"] == ["sleep"]
            s.kill()
        finally: p.kill()
    print("bien")


prueba() if "--prueba" in sys.argv else main(sys.argv[1:])
