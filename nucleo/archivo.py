"""Ventana de archivos del sistema (portal FileChooser). elegir(metodo, titulo, opciones) -> ruta, o None si se cancela.
elegir_varios: lo mismo, con la lista de rutas (vacia si se cancela)."""
import os
from gi.repository import Gio, GLib


def elegir(metodo, titulo, opciones):
    return next(iter(elegir_varios(metodo, titulo, opciones)), None)


def elegir_varios(metodo, titulo, opciones):
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    ficha = f"escritorio{os.getpid()}"
    pedido = f"/org/freedesktop/portal/desktop/request/{bus.get_unique_name()[1:].replace('.', '_')}/{ficha}"
    espera, rutas = GLib.MainLoop(), []

    def respuesta(_b, _q, _o, _i, _s, datos):
        codigo, r = datos.unpack()
        if codigo == 0 and r.get("uris"):
            rutas.extend(filter(None, (Gio.File.new_for_uri(u).get_path() for u in r["uris"])))
        espera.quit()

    bus.signal_subscribe("org.freedesktop.portal.Desktop", "org.freedesktop.portal.Request", "Response", pedido, None, 0, respuesta)
    bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.FileChooser", metodo,
                  GLib.Variant("(ssa{sv})", ("", titulo, {"handle_token": GLib.Variant("s", ficha), **opciones})), None, 0, -1, None)
    espera.run()
    return rutas
