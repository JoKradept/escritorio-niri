# Lo que suena en el equipo, para las barras de la galleta (LogoVisualisation.cs de osu!).
#   python3 -I espectro.py        30 veces por segundo, un renglon JSON con 200 barras de 0 a 1; en silencio, nada
# Lee la salida de sonido, no el microfono. No guarda nada. `stream.monitor` evita que WirePlumber crea que
# alguien usa un microfono y pase los audifonos Bluetooth a modo llamada.
import array, cmath, json, math, os, signal, subprocess, sys, time

N, TASA, BARRAS, SALTO = 512, 44100, 200, 5
VENTANA = [0.5 - 0.5 * math.cos(2 * math.pi * i / N) for i in range(N)]
GIROS = [cmath.exp(-2j * math.pi * i / N) for i in range(N // 2)]
ORDEN = [int(f"{i:09b}"[::-1], 2) for i in range(N)]


def fuerzas(x):
    """256 frecuencias: una onda a todo volumen da 1."""
    a = [x[j] * VENTANA[j] for j in ORDEN]
    n = 2
    while n <= N:
        m, paso = n // 2, N // n
        for k in range(m):
            g = GIROS[k * paso]
            for i in range(k, N, n):
                u, v = a[i], a[i + m] * g
                a[i], a[i + m] = u + v, u - v
        n *= 2
    return [abs(c) * 4 / N for c in a[:N // 2]]


def principal():
    graba = subprocess.Popen(["pw-record", "--rate", str(TASA), "--channels", "1", "--raw", "--format", "f32", "--latency", "1024",
                              "-P", '{ stream.capture.sink = true, stream.monitor = true, node.passive = true, node.name = "escritorio-espectro", media.name = "Barras de la galleta" }', "-"],
                             stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit())
    try:
        os.set_blocking(graba.stdout.fileno(), False)
        barras, corre, junto, antes, tocaba, callado = [0.0] * BARRAS, 0, b"", time.monotonic(), 0, False
        while graba.poll() is None:
            time.sleep(1 / 30)
            while (d := graba.stdout.read(65536)):
                junto = (junto + d)[-4 * (N + 1):]
            ahora = time.monotonic()
            baja, antes = (ahora - antes) * 2.4, ahora
            barras = [max(0.0, b - baja * (b + 0.03)) for b in barras]
            if ahora >= tocaba and len(junto) >= 4 * N:       # cada 50 ms, como osu!
                tocaba = ahora + 0.045
                x = array.array("f", junto[:len(junto) // 4 * 4])[-N:]
                junto = b""
                if max(map(abs, x)) > 0.001:
                    f = fuerzas(x)
                    barras = [max(b, min(1.0, f[(i + corre) % BARRAS] * 0.5)) for i, b in enumerate(barras)]
                corre = (corre + SALTO) % BARRAS
            if any(barras) or callado:
                print(json.dumps([round(b, 3) for b in barras], separators=(",", ":")), flush=True)
            callado = any(barras)
    except BrokenPipeError:
        os.dup2(os.open(os.devnull, os.O_WRONLY), 1)
    finally:
        graba.kill()


if "--prueba" in sys.argv:
    f = fuerzas([math.sin(2 * math.pi * 20 * i / N) for i in range(N)])
    assert f.index(max(f)) == 20 and abs(f[20] - 1) < 0.01 and f[40] < 0.001, f[18:23]
    print("bien")
else:
    principal()
