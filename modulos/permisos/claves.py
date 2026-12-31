#!/usr/bin/env python3
"""Pide las contrasenas de rbw (pinentry-gnome3) y del llavero en la UI propia.

Toma el lugar de gcr-prompter: atiende org.gnome.keyring.SystemPrompter. La contrasena viaja
cifrada por D-Bus (Gcr.SecretExchange). Si la UI no esta corriendo, cede el lugar al original.
"""
import os, sys
import gi
gi.require_version("Gcr", "3")
from gi.repository import Gcr, Gio, GLib
sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
from comun import Pregunta, ui_viva

ORIGINAL = "/usr/lib/gcr-prompter"
NOMBRE = "org.gnome.keyring.SystemPrompter"
RUTA = "/org/gnome/keyring/Prompter"
RETORNO = "org.gnome.keyring.internal.Prompter.Callback"
OCIO = 30       # segundos sin nada que hacer antes de salir (D-Bus lo vuelve a arrancar)
XML = """<node><interface name='org.gnome.keyring.internal.Prompter'>
<method name='BeginPrompting'><arg type='o' name='callback' direction='in'/></method>
<method name='PerformPrompt'><arg type='o' name='callback' direction='in'/><arg type='s' name='type' direction='in'/>
<arg type='a{sv}' name='properties' direction='in'/><arg type='s' name='exchange' direction='in'/></method>
<method name='StopPrompting'><arg type='o' name='callback' direction='in'/></method>
</interface></node>"""


# Lo que gcr manda en ingles por defecto.
TRADUCE = {"Cancel": "Cancelar", "Continue": "Continuar", "OK": "Aceptar", "Unlock": "Desbloquear", "Yes": "Sí", "No": "No"}


class Turno:
    def __init__(self, bus, quien, ruta):
        self.bus, self.quien, self.ruta = bus, quien, ruta
        self.cambio, self.recibido = Gcr.SecretExchange.new(None), False
        self.props, self.pregunta = {}, None

    def llamar(self, metodo, args):
        self.bus.call(self.quien, self.ruta, RETORNO, metodo, args, None, Gio.DBusCallFlags.NO_AUTO_START, -1, None, None)

    def lista(self, respuesta="", clave=None, props=None):
        enviado = self.cambio.send(clave, -1) if self.recibido else self.cambio.begin()
        self.llamar("PromptReady", GLib.Variant("(sa{sv}s)", (respuesta, props or {}, enviado)))

    def preguntar(self, tipo, props, recibido):
        if not self.cambio.receive(recibido):
            raise ValueError("intercambio invalido")
        self.recibido = True
        self.props.update(props)
        p = self.props
        def texto(k):
            t = p.get(k) or ""
            t = t.replace("_", "") if k.endswith("label") else t      # "_Continuar": la tecla rapida de GTK
            return TRADUCE.get(t, t)
        self.pregunta = Pregunta({
            "tipo": "confirmar" if tipo == "confirm" else "clave",
            "titulo": texto("message") or texto("title"), "mensaje": texto("description"), "aviso": texto("warning"),
            "nueva": bool(p.get("password-new")), "eleccion": texto("choice-label"), "marcada": bool(p.get("choice-chosen")),
            "continuar": texto("continue-label"), "cancelar": texto("cancel-label")}, self.contestada)

    def contestada(self, r):
        self.pregunta = None
        props = {}
        if r and self.props.get("choice-label"):
            self.props["choice-chosen"] = bool(r.get("marcada"))
            props["choice-chosen"] = GLib.Variant("v", GLib.Variant("b", self.props["choice-chosen"]))   # gcr lo espera envuelto dos veces
        if r and r.get("ok"):
            self.lista("yes", r.get("clave") or None, props)
        else:
            self.lista("no", None, props)


class Servicio:
    def __init__(self, bucle):
        self.bucle, self.turnos, self.ocio = bucle, [], 0
        self.descansar()

    def descansar(self):
        if self.ocio:
            GLib.source_remove(self.ocio)
            self.ocio = 0
        if not self.turnos:
            self.ocio = GLib.timeout_add_seconds(OCIO, self.bucle.quit)

    def buscar(self, quien, ruta):
        return next((t for t in self.turnos if (t.quien, t.ruta) == (quien, ruta)), None)

    def quitar(self, turno):
        if turno not in self.turnos:
            return
        primero = turno is self.turnos[0]
        self.turnos.remove(turno)
        Gio.bus_unwatch_name(turno.vigia)
        if turno.pregunta:
            turno.pregunta.quitar()
        if primero and self.turnos:
            self.turnos[0].lista()
        self.descansar()

    def metodo(self, bus, quien, ruta, interfaz, nombre, args, inv):
        a = args.unpack()
        turno = self.buscar(quien, a[0])
        if nombre == "BeginPrompting":
            if turno:
                return inv.return_dbus_error("org.gnome.keyring.Prompter.InProgress", "ya hay una pregunta")
            turno = Turno(bus, quien, a[0])
            turno.vigia = Gio.bus_watch_name_on_connection(bus, quien, 0, None, lambda *_: self.quitar(turno))
            self.turnos.append(turno)
            self.descansar()
            inv.return_value(None)
            if self.turnos[0] is turno:
                turno.lista()
        elif not turno:
            inv.return_dbus_error("org.gnome.keyring.Prompter.Failed", "no hay pregunta")
        elif nombre == "PerformPrompt":
            if turno.pregunta or turno is not self.turnos[0]:
                return inv.return_dbus_error("org.gnome.keyring.Prompter.InProgress", "ya hay una pregunta")
            try:
                turno.preguntar(a[1], a[2], a[3])
            except ValueError as e:
                return inv.return_dbus_error("org.gnome.keyring.Prompter.Failed", str(e))
            inv.return_value(None)
        elif nombre == "StopPrompting":
            inv.return_value(None)
            turno.llamar("PromptDone", None)
            self.quitar(turno)


def main():
    if not ui_viva():
        os.execv(ORIGINAL, [ORIGINAL])
    bucle = GLib.MainLoop()
    servicio = Servicio(bucle)
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    bus.register_object(RUTA, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], servicio.metodo, None, None)
    Gio.bus_own_name_on_connection(bus, NOMBRE, 0, None, lambda *_: bucle.quit())
    bucle.run()


main()
