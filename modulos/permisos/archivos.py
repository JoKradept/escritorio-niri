"""Elegir archivos para otras apps (subir en LibreWolf, guardar como...): abre yazi en una ventana flotante.

Lo carga portal.py. Atiende org.freedesktop.impl.portal.FileChooser.
"""
import os, re, shutil, tempfile
from gi.repository import Gio, GLib

AQUI = os.path.dirname(os.path.realpath(__file__))
IFAZ = "org.freedesktop.impl.portal.FileChooser"
BIEN, CANCELADO, MAL = 0, 1, 2
_args = "<arg type='o' direction='in'/>" + "<arg type='s' direction='in'/>" * 3 + "<arg type='a{sv}' direction='in'/><arg type='u' direction='out'/><arg type='a{sv}' direction='out'/>"
# Con el tema de yazi de cada quien, si tiene.
for _c in ("yazi", "yazi-carpeta"):
    _tema, _suyo = os.path.join(AQUI, _c, "theme.toml"), os.path.expanduser("~/.config/yazi/theme.toml")
    if os.path.exists(_suyo) and not os.path.lexists(_tema):
        try:
            os.symlink(_suyo, _tema)
        except OSError:
            pass
XML = f"<interface name='{IFAZ}'>" + "".join(f"<method name='{m}'>{_args}</method>" for m in ("OpenFile", "SaveFile", "SaveFiles")) + "</interface>"


def ruta(bytes_):
    """Las rutas llegan como bytes terminados en cero."""
    return os.fsdecode(bytes(bytes_).rstrip(b"\0")) if bytes_ else ""


def libre(destino):
    """No pisar un archivo que ya existe: agrega (1), (2)..."""
    base, ext = os.path.splitext(destino)
    n, r = 1, destino
    while os.path.exists(r):
        r, n = f"{base} ({n}){ext}", n + 1
    return r


class Eleccion:
    def __init__(self, bus, info_pedido, metodo, handle, titulo, opciones, inv):
        self.bus, self.metodo, self.op, self.inv = bus, metodo, opciones, inv
        self.tmp = tempfile.mkdtemp(prefix="escritorio-archivos-", dir=os.environ.get("XDG_RUNTIME_DIR"))
        self.salida = os.path.join(self.tmp, "elegido")
        self.pedido = bus.register_object(handle, info_pedido, self.quitar, None, None)
        self.carpeta = metodo != "OpenFile" or bool(opciones.get("directory"))
        inicio = ruta(opciones.get("current_file")) or ruta(opciones.get("current_folder"))
        if not os.path.exists(inicio):
            inicio = os.path.dirname(inicio) if os.path.isdir(os.path.dirname(inicio)) else ""
        if not inicio:
            baja = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD)
            inicio = baja if baja and os.path.isdir(baja) else os.path.expanduser("~")
        if self.carpeta:
            ayuda = "s: guardar aquí" if metodo != "OpenFile" else "s: elegir esta carpeta"
        elif opciones.get("multiple"):
            ayuda = "Enter: elegir   Espacio: marcar varios"
        else:
            ayuda = "Enter: elegir"
        nombre = opciones.get("current_name") if metodo == "SaveFile" else ""
        cabeza = "   ".join(x for x in (titulo or "Elegir archivo", nombre, ayuda, "q: cancelar") if x)
        # kitty evalua la plantilla y el nombre puede venir de una pagina web: solo pasan letras y puntuacion simple.
        cabeza = re.sub(r"[^\w .,:()+-]", "", cabeza)[:160]
        try:
            self.proc = Gio.Subprocess.new(
                ["kitty", "--class=escritorio-archivos", "--title=" + cabeza, "-o", "confirm_os_window_close=0",
                 "-o", "tab_bar_min_tabs=1", "-o", "tab_bar_edge=top", "-o", "tab_title_template= " + cabeza + " ", "-o", "tab_title_max_length=0",
                 "env", "YAZI_CONFIG_HOME=" + os.path.join(AQUI, "yazi-carpeta" if self.carpeta else "yazi"),
                 "yazi", ("--cwd-file=" if self.carpeta else "--chooser-file=") + self.salida, "--", inicio], Gio.SubprocessFlags.NONE)
        except GLib.Error as e:
            print("no se pudo abrir yazi:", e.message, flush=True)
            return self.contestar(MAL)
        self.proc.wait_async(None, self.listo)

    def quitar(self, bus, quien, ruta_, interfaz, nombre, args, inv):
        inv.return_value(None)
        self.proc.send_signal(15)
        self.contestar(CANCELADO)

    def listo(self, proc, res):
        try:
            proc.wait_finish(res)
            with open(self.salida, "rb") as f:
                rutas = [os.fsdecode(r) for r in f.read().split(b"\n") if r]
        except (GLib.Error, OSError):
            rutas = []
        if not rutas:
            return self.contestar(CANCELADO)
        if self.metodo == "SaveFile":
            nombre = os.path.basename(self.op.get("current_name") or ruta(self.op.get("current_file")) or "archivo")
            rutas = [libre(os.path.join(rutas[0], nombre))]
        elif self.metodo == "SaveFiles":
            rutas = [libre(os.path.join(rutas[0], os.path.basename(ruta(f)))) for f in self.op.get("files", [])]
        elif not self.carpeta:
            rutas = [r for r in rutas if os.path.isfile(r)]
            if not self.op.get("multiple"):
                rutas = rutas[:1]
            if not rutas:
                return self.contestar(CANCELADO)
        self.contestar(BIEN, {"uris": GLib.Variant("as", [GLib.filename_to_uri(r, None) for r in rutas]), "writable": GLib.Variant("b", True)})

    def contestar(self, codigo, datos=None):
        inv, self.inv = self.inv, None
        if not inv:
            return
        self.bus.unregister_object(self.pedido)
        shutil.rmtree(self.tmp, ignore_errors=True)
        inv.return_value(GLib.Variant("(ua{sv})", (codigo, datos or {})))


def registrar(bus, objeto, info_pedido):
    info = Gio.DBusNodeInfo.new_for_xml(f"<node>{XML}</node>").interfaces[0]

    def metodo(bus, quien, ruta_, interfaz, nombre, args, inv):
        a = args.unpack()
        try:
            Eleccion(bus, info_pedido, nombre, a[0], a[3], a[4], inv)
        except Exception as e:
            print("no se pudo elegir:", e, flush=True)
            inv.return_value(GLib.Variant("(ua{sv})", (MAL, {})))
    bus.register_object(objeto, info, metodo, None, None)
