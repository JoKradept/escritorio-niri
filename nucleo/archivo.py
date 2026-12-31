"""Ventana de archivos del sistema (portal FileChooser). elegir(metodo, titulo, opciones) -> ruta, o None si se cancela."""
import os
from gi.repository import Gio, GLib


def elegir(metodo, titulo, opciones):
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    ficha = f"escritorio{os.getpid()}"
    pedido = f"/org/freedesktop/portal/desktop/request/{bus.get_unique_name()[1:].replace('.', '_')}/{ficha}"
    espera, ruta = GLib.MainLoop(), None

    def respuesta(_b, _q, _o, _i, _s, datos):
        nonlocal ruta
        codigo, r = datos.unpack()
        if codigo == 0 and r.get("uris"):
            ruta = Gio.File.new_for_uri(r["uris"][0]).get_path()
        espera.quit()

    bus.signal_subscribe("org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request", "Response", pedido, None, 0, respuesta)
    bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.FileChooser", metodo,
                  GLib.Variant("(ssa{sv})", ("", titulo, {"handle_token": GLib.Variant("s", ficha), **opciones})), None, 0, -1, None)
    espera.run()
    return ruta
