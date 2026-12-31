#!/usr/bin/env python3
"""Une cuadros de algo que se va desplazando en una sola imagen alta.
larga.py <salida.ppm>: recibe por la entrada la ruta de cada cuadro (PPM), en orden, y la borra. Por cada uno contesta
"<alto> si" o "<alto> no" (no encontro donde va: se movio demasiado). Al cerrarse la entrada escribe la imagen.
larga.py --prueba: revisa que una pagina inventada quede identica."""
import os, sys
import numpy as np


def leer(ruta):
    with open(ruta, "rb") as f:
        assert f.readline().strip() == b"P6"
        ancho, alto = map(int, f.readline().split())
        f.readline()
        return np.frombuffer(f.read(), np.uint8).reshape(alto, ancho, 3)


def huella(c):
    """Cada renglon resumido en unos 60 promedios: alcanza para reconocerlo y es rapido de comparar."""
    n = max(1, c.shape[1] // 60)
    g = c[:, : c.shape[1] // n * n].astype(np.float32).mean(axis=2)
    return g.reshape(len(c), -1, n).mean(axis=2)


def corrimiento(a, b):
    """Cuantos renglones bajo el contenido de `a` a `b` (negativo: subio), o None si no se reconoce;
    y cuantos renglones de arriba no se movieron (un encabezado fijo)."""
    alto = len(a)
    # La orilla puede cambiar (una barra de desplazamiento): basta con que coincida 9 de cada 10 partes.
    igual = lambda x, y: (np.abs(x - y) < 2.5).mean(axis=1) >= 0.9
    quieto = igual(a, b)
    if quieto.mean() > 0.995:
        return 0, 0
    # Lo que no se movio arriba y abajo (encabezados fijos) no dice nada del desplazamiento.
    arriba = int(np.argmin(quieto))
    abajo = alto - int(np.argmin(quieto[::-1]))
    dice = b.std(axis=1) > 1.5              # los renglones lisos se parecen a cualquiera
    mejor, puntos = None, 0.0
    for d in sorted(range(-(abajo - arriba) + 12, abajo - arriba - 11), key=abs):
        y1, y2 = max(arriba, arriba - d), min(abajo, abajo - d)     # renglones de b que estaban en a
        util = dice[y1:y2]
        n = int(util.sum())
        if d == 0 or n < 8 or n <= puntos:
            continue
        bien = int((igual(a[y1 + d:y2 + d], b[y1:y2]) & util).sum())
        if bien >= 0.8 * n and bien > puntos:
            mejor, puntos = d, bien
    return mejor, arriba


class Rollo:
    def __init__(self):
        self.hoja, self.alto, self.y, self.antes = None, 0, 0, None

    def agregar(self, c):
        h = huella(c)
        if self.hoja is None:
            self.hoja, self.alto, self.antes = c.copy(), len(c), h
            return True
        if h.shape != self.antes.shape:
            return False
        d, fijo = corrimiento(self.antes, h)
        if d is None:
            return False
        if d == 0:
            return True
        # El encabezado fijo solo va una vez, en el primer cuadro. Lo fijo de abajo lo tapa el cuadro siguiente.
        self.y, self.antes = self.y + d, h
        fin = self.y + len(c)
        if fin > self.alto:
            if fin > len(self.hoja):
                self.hoja = np.concatenate([self.hoja, np.zeros((max(fin - len(self.hoja), len(self.hoja)), *c.shape[1:]), np.uint8)])
            self.hoja[self.y + fijo:fin] = c[fijo:]
            self.alto = fin
        return True


def escribir(ruta, c):
    with open(ruta, "wb") as f:
        f.write(b"P6\n%d %d\n255\n" % (c.shape[1], c.shape[0]))
        f.write(c.tobytes())


def prueba():
    azar = np.random.default_rng(1)
    pagina = np.full((3000, 640, 3), 245, np.uint8)
    for y in range(10, 2980, 24):           # renglones de "letras", con huecos lisos entre ellos
        pagina[y:y + 14, 20:azar.integers(200, 600)] = 245
        for x in range(20, 600, 9):
            if azar.random() < 0.8:
                pagina[y + azar.integers(0, 5):y + 14, x:x + azar.integers(3, 8)] = azar.integers(0, 120)
    for encabezado, pie in ((0, 0), (40, 30)):
        def ver(y):
            c = pagina[y:y + 400].copy()
            c[:encabezado], c[400 - pie:] = (30, 90, 200), (10, 60, 20)
            c[encabezado // 2, 100:300 if encabezado else 100] = 255
            c[y * 380 // 2600:y * 380 // 2600 + 20, 632:] = 90      # barra de desplazamiento
            return c
        r = Rollo()
        assert r.agregar(ver(0))
        y = 0
        for paso in (0, 7, 60, 200, -50, 120, 3, 250, 250, 90):
            y += paso
            assert r.agregar(ver(y)), paso
            assert r.y == y, (paso, r.y, y)
        assert not r.agregar(ver(y + 900)), "un salto grande no se debe inventar"
        assert r.agregar(ver(y + 30)) and r.y == y + 30
        y += 30
        assert r.alto == y + 400
        assert (r.hoja[encabezado + 1:r.alto - pie, :632] == pagina[encabezado + 1:r.alto - pie, :632]).all()
    print("bien")


if sys.argv[1] == "--prueba":
    prueba()
    sys.exit()
rollo = Rollo()
for ruta in sys.stdin:
    ruta = ruta.strip()
    try:
        bien = rollo.agregar(leer(ruta))
    finally:
        os.remove(ruta)
    print(rollo.alto, "si" if bien else "no", flush=True)
if rollo.hoja is None:
    sys.exit(1)
escribir(sys.argv[1], rollo.hoja[:rollo.alto])
