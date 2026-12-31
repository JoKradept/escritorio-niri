"""Lo que comparten claves.py y portal.py: preguntarle algo a la UI por su socket."""
import json, os, socket
from gi.repository import Gio, GLib

RUTA = os.environ.get("ESCRITORIO_PERMISOS") or os.path.join(
    os.environ.get("XDG_RUNTIME_DIR", "/run/user/%d" % os.getuid()),
    "escritorio-permisos-%s.sock" % os.environ.get("WAYLAND_DISPLAY", "wayland-1"))


def ui_viva():
    s = socket.socket(socket.AF_UNIX)
    s.settimeout(1)
    try:
        s.connect(RUTA)
        return True
    except OSError:
        return False
    finally:
        s.close()


class Pregunta:
    """Manda `datos` y llama a `al_responder(dict | None)` una sola vez. None: no hubo respuesta."""

    def __init__(self, datos, al_responder):
        self.al_responder, self.con = al_responder, None
        try:
            self.con = Gio.SocketClient().connect(Gio.UnixSocketAddress.new(RUTA), None)
            self.con.get_output_stream().write_all((json.dumps(datos) + "\n").encode(), None)
        except GLib.Error:
            GLib.idle_add(self.terminar, None)
            return
        self.lector = Gio.DataInputStream.new(self.con.get_input_stream())
        self.lector.read_line_async(GLib.PRIORITY_DEFAULT, None, self.leido)

    def leido(self, lector, res):
        try:
            linea, _ = lector.read_line_finish_utf8(res)
            self.terminar(json.loads(linea) if linea else None)
        except (GLib.Error, ValueError):
            self.terminar(None)

    def terminar(self, r):
        cb, self.al_responder = self.al_responder, None
        if self.con:
            self.con.close(None)
        if cb:
            cb(r)
        return False

    def quitar(self):
        """La pregunta ya no importa: se cierra sin avisar."""
        self.al_responder = None
        if self.con:
            self.con.get_socket().shutdown(True, True)
