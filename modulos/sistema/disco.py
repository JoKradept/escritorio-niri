#!/usr/bin/env python3
"""Almacenamiento. disco.py medir | vaciar papelera|miniaturas | --prueba"""
import json, os, shutil, stat, subprocess, sys


def xdg(var, fabrica):
    v = os.environ.get(var, "")
    return v if os.path.isabs(v) else os.path.join(os.path.expanduser("~"), fabrica)


def datos():
    return xdg("XDG_DATA_HOME", ".local/share")


def cache():
    return xdg("XDG_CACHE_HOME", ".cache")


def pesa(ruta):
    """Bytes de una carpeta, sin seguir enlaces."""
    total, faltan = 0, [ruta]
    while faltan:
        try:
            with os.scandir(faltan.pop()) as it:
                for e in it:
                    try:
                        if e.is_dir(follow_symlinks=False):
                            faltan.append(e.path)
                        total += e.stat(follow_symlinks=False).st_size
                    except OSError:
                        pass
        except OSError:
            pass
    return total


def montajes(texto):
    """Un punto por dispositivo (btrfs repite uno por subvolumen): el mas corto."""
    sale = {}
    for linea in texto.splitlines():
        fuente, punto, tipo = linea.split()[:3]
        punto = punto.replace("\\040", " ")
        if not fuente.startswith("/dev/") or fuente.startswith("/dev/loop") or tipo in ("squashfs", "iso9660"):
            continue
        if fuente not in sale or len(punto) < len(sale[fuente]):
            sale[fuente] = punto
    return sorted(sale.values())


def discos():
    with open("/proc/mounts") as f:
        puntos = montajes(f.read())
    sale = []
    for p in puntos:
        try:
            u = shutil.disk_usage(p)
        except OSError:
            continue
        sale.append({"punto": p, "usado": u.used, "total": u.total})
    return sale


def huerfanos():
    if not shutil.which("pacman"):
        return None
    return subprocess.run(["pacman", "-Qtdq"], capture_output=True, text=True, timeout=30).stdout.split()


def medir():
    papelera = os.path.join(datos(), "Trash")
    try:
        cosas = len(os.listdir(os.path.join(papelera, "files")))
    except OSError:
        cosas = 0
    pac = "/var/cache/pacman/pkg"
    return {"discos": discos(), "papelera": pesa(papelera) if cosas else 0, "cosas": cosas,
            "miniaturas": pesa(os.path.join(cache(), "thumbnails")),
            "pacman": pesa(pac) if os.path.isdir(pac) else None, "huerfanos": huerfanos()}


def limpiar(carpeta):
    """Borra lo de dentro. Los enlaces se quitan sin entrar en ellos. Devuelve cuantos no se pudieron."""
    try:
        e = os.lstat(carpeta)
    except FileNotFoundError:
        return 0
    if not stat.S_ISDIR(e.st_mode) or e.st_uid != os.getuid():
        raise ValueError(f"No toco {os.path.basename(carpeta)}: es un enlace o no es tu carpeta")
    mal = 0
    with os.scandir(carpeta) as it:
        for c in list(it):
            try:
                shutil.rmtree(c.path) if c.is_dir(follow_symlinks=False) else os.remove(c.path)
            except OSError:
                mal += 1
    return mal


def vaciar(que):
    if que == "miniaturas":
        mal = limpiar(os.path.join(cache(), "thumbnails"))
    else:
        base = os.path.join(datos(), "Trash")
        if os.path.islink(base):
            raise ValueError("No toco la papelera: es un enlace")
        mal = sum(limpiar(os.path.join(base, c)) for c in ("files", "info", "expunged"))
    if mal:
        raise ValueError(f"No se pudieron borrar {mal} cosas (revisa sus permisos)")


def prueba():
    import tempfile
    d = tempfile.mkdtemp()
    os.environ.update(XDG_DATA_HOME=d + "/datos", XDG_CACHE_HOME=d + "/cache")
    for c in ("datos/Trash/files/sub", "datos/Trash/info", "cache/thumbnails/large", "fuera"):
        os.makedirs(f"{d}/{c}")
    for a in ("datos/Trash/files/sub/x", "cache/thumbnails/large/y", "fuera/importante"):
        open(f"{d}/{a}", "w").write("hola")
    os.symlink(d + "/fuera", d + "/datos/Trash/files/enlace")
    os.symlink(d + "/fuera/importante", d + "/cache/thumbnails/enlace")
    assert pesa(d + "/datos/Trash") < 20000
    vaciar("papelera")
    vaciar("miniaturas")
    assert os.listdir(d + "/datos/Trash/files") == [] and os.listdir(d + "/cache/thumbnails") == []
    assert open(d + "/fuera/importante").read() == "hola"
    os.rmdir(d + "/cache/thumbnails")
    os.symlink(d + "/fuera", d + "/cache/thumbnails")
    try:
        vaciar("miniaturas")
        raise AssertionError("siguio un enlace")
    except ValueError:
        pass
    assert os.path.exists(d + "/fuera/importante")
    assert montajes("/dev/a /home btrfs\n/dev/a / btrfs\ntmpfs /tmp tmpfs\n/dev/b /mnt/mi\\040disco ext4\n") == ["/", "/mnt/mi disco"]
    shutil.rmtree(d)
    print("disco.py: bien")


if __name__ == "__main__":
    try:
        if sys.argv[1] == "--prueba":
            prueba()
        elif sys.argv[1] == "medir":
            print(json.dumps(medir()))
        elif sys.argv[1] == "vaciar" and sys.argv[2] in ("papelera", "miniaturas"):
            vaciar(sys.argv[2])
    except (OSError, ValueError) as e:
        sys.exit(str(e))
