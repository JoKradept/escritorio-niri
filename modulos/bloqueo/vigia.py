#!/usr/bin/env python3
"""Bloquea antes de que el equipo se duerma, lo pida quien lo pida: la tapa, un boton o `systemctl suspend`.
  vigia.py <bloquear.sh>     corre hasta que se cierra su entrada (la UI) o se va logind
  vigia.py --prueba          revisa el orden
logind espera (5 s como mucho) a quien tenga un inhibidor "delay": se suelta con la pantalla ya tapada. No pide permisos."""
import os, subprocess, sys

LOGIN = ("org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager")


class Vigia:
    def __init__(self, tomar, bloquear):
        self.tomar, self.bloquear = tomar, bloquear
        self.freno = tomar()

    def duerme(self, si):
        if si:
            try:
                self.bloquear()
            finally:
                self.soltar()
        elif self.freno is None:        # ya desperto
            self.freno = self.tomar()

    def soltar(self):
        if self.freno is not None:
            os.close(self.freno)
            self.freno = None


def main(guion):
    from gi.repository import Gio, GLib
    bus, bucle = Gio.bus_get_sync(Gio.BusType.SYSTEM, None), GLib.MainLoop()

    def tomar():
        que = GLib.Variant("(ssss)", ("sleep", "Escritorio", "Bloquear antes de dormir", "delay"))
        r, fds = bus.call_with_unix_fd_list_sync(*LOGIN, "Inhibit", que, GLib.VariantType("(h)"), Gio.DBusCallFlags.NONE, -1, None, None)
        return fds.get(r.unpack()[0])

    vigia = []
    # Primero se escucha y luego se toma: asi no se pierde un aviso entre las dos cosas.
    bus.signal_subscribe(LOGIN[0], LOGIN[2], "PrepareForSleep", LOGIN[1], None, Gio.DBusSignalFlags.NONE, lambda *a: vigia[0].duerme(a[5].unpack()[0]))
    vigia.append(Vigia(tomar, lambda: subprocess.run([guion], stdin=subprocess.DEVNULL)))
    Gio.bus_watch_name_on_connection(bus, LOGIN[0], Gio.BusNameWatcherFlags.NONE, None, lambda *_: bucle.quit())
    GLib.io_add_watch(0, GLib.PRIORITY_DEFAULT, GLib.IOCondition.HUP, lambda *_: bucle.quit())
    bucle.run()


def prueba():
    hecho = []

    def tomar():
        hecho.append("toma")
        return os.open(os.devnull, os.O_RDONLY)
    v = Vigia(tomar, lambda: hecho.append("bloquea" if v.freno is not None else "tarde"))
    v.duerme(True)
    assert hecho == ["toma", "bloquea"] and v.freno is None, hecho
    v.duerme(False)
    v.duerme(False)
    assert hecho == ["toma", "bloquea", "toma"] and v.freno is not None, hecho

    def falla():
        raise OSError
    v.bloquear = falla
    try:
        v.duerme(True)
    except OSError:
        pass
    assert v.freno is None      # si el bloqueo falla, no deja a logind esperando
    print("bien")


if __name__ == "__main__":
    prueba() if sys.argv[1:] == ["--prueba"] else main(sys.argv[1])
