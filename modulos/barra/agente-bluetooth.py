#!/usr/bin/env python3
"""Agente de emparejamiento de BlueZ: pregunta en la UI y le contesta a bluetoothd.

Sin un agente BlueZ rechaza casi todo emparejamiento. Lo arranca Emparejar.qml y hablan por
stdin/stdout, una linea JSON por mensaje:
  sale   {"id": 1, "tipo": "codigo|permitir|conectar|pin|clave|mostrar", "nombre": "...", "codigo": "..."}
         {"quitar": 1}      la pregunta 1 ya no importa
  entra  {"id": 1, "ok": true, "texto": "0000"}
Se va cuando la UI cierra stdin; BlueZ quita el agente solo.
"""
import json, sys
import gi
from gi.repository import Gio, GioUnix, GLib

RUTA = "/escritorio/agente"
BLUEZ, ADAPTADOR, APARATO = "org.bluez", "org.bluez.Adapter1", "org.bluez.Device1"
PROPS = "org.freedesktop.DBus.Properties"
ESPERA = 55     # s; bluetoothd se rinde a los 60
XML = """<node><interface name='org.bluez.Agent1'>
<method name='Release'/><method name='Cancel'/>
<method name='RequestPinCode'><arg type='o' direction='in'/><arg type='s' direction='out'/></method>
<method name='DisplayPinCode'><arg type='o' direction='in'/><arg type='s' direction='in'/></method>
<method name='RequestPasskey'><arg type='o' direction='in'/><arg type='u' direction='out'/></method>
<method name='DisplayPasskey'><arg type='o' direction='in'/><arg type='u' direction='in'/><arg type='q' direction='in'/></method>
<method name='RequestConfirmation'><arg type='o' direction='in'/><arg type='u' direction='in'/></method>
<method name='RequestAuthorization'><arg type='o' direction='in'/></method>
<method name='AuthorizeService'><arg type='o' direction='in'/><arg type='s' direction='in'/></method>
</interface></node>"""
TIPOS = {"RequestPinCode": "pin", "RequestPasskey": "clave", "RequestConfirmation": "codigo",
         "RequestAuthorization": "permitir", "AuthorizeService": "conectar",
         "DisplayPinCode": "mostrar", "DisplayPasskey": "mostrar"}


def decir(d):
    print(json.dumps(d), flush=True)


class Agente:
    def __init__(self, bus):
        self.bus, self.id = bus, 0
        self.actual = None      # {"id", "tipo", "ruta", "codigo", "inv", "reloj"}
        bus.register_object(RUTA, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], self.metodo, None, None)
        bus.signal_subscribe(BLUEZ, PROPS, "PropertiesChanged", None, APARATO,
                             Gio.DBusSignalFlags.MATCH_ARG0_NAMESPACE, self.cambio)
        # Tambien cuando bluetoothd se reinicia.
        Gio.bus_watch_name_on_connection(bus, BLUEZ, 0, lambda *_: self.registrar(), lambda *_: self.quitar())

    def llamar(self, ruta, interfaz, metodo, args):
        return self.bus.call_sync(BLUEZ, ruta, interfaz, metodo, args, None, 0, 5000, None)

    def poner(self, ruta, interfaz, prop, valor):
        try:
            self.llamar(ruta, PROPS, "Set", GLib.Variant("(ssv)", (interfaz, prop, valor)))
        except GLib.Error as e:
            print(f"{prop}: {e.message}", file=sys.stderr, flush=True)

    def registrar(self):
        try:
            self.llamar("/org/bluez", "org.bluez.AgentManager1", "RegisterAgent", GLib.Variant("(os)", (RUTA, "KeyboardDisplay")))
            self.llamar("/org/bluez", "org.bluez.AgentManager1", "RequestDefaultAgent", GLib.Variant("(o)", (RUTA,)))
            objetos = self.llamar("/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects", None).unpack()[0]
        except GLib.Error as e:
            print(f"no pude registrar el agente: {e.message}", file=sys.stderr, flush=True)
            return
        # Con Pairable apagado el equipo se ve, pero rechaza a todos.
        for ruta, ifaces in objetos.items():
            if ifaces.get(ADAPTADOR, {}).get("Pairable") is False:
                self.poner(ruta, ADAPTADOR, "Pairable", GLib.Variant("b", True))

    def nombre(self, ruta):
        try:
            return self.llamar(ruta, PROPS, "Get", GLib.Variant("(ss)", (APARATO, "Alias"))).unpack()[0]
        except GLib.Error:
            return ruta.rsplit("dev_", 1)[-1].replace("_", ":")

    def metodo(self, bus, quien, ruta, interfaz, nombre, args, inv):
        if nombre in ("Release", "Cancel"):
            self.quitar()
            inv.return_value(None)
            return
        args, tipo = args.unpack(), TIPOS[nombre]
        codigo = ""
        if nombre in ("RequestConfirmation", "DisplayPasskey"):
            codigo = "%06d" % args[1]
        elif nombre == "DisplayPinCode":
            codigo = args[1]
        muestra = tipo == "mostrar"
        if muestra:
            inv.return_value(None)
            # DisplayPasskey llega otra vez con cada tecla que se escribe en el aparato.
            a = self.actual
            if a and (a["tipo"], a["ruta"], a["codigo"]) == (tipo, args[0], codigo):
                return
        self.quitar()
        self.id += 1
        self.actual = {"id": self.id, "tipo": tipo, "ruta": args[0], "codigo": codigo, "inv": None if muestra else inv,
                       "reloj": GLib.timeout_add_seconds(ESPERA, self.vencer)}
        decir({"id": self.id, "tipo": tipo, "nombre": self.nombre(args[0]), "codigo": codigo})

    def soltar(self):
        a, self.actual = self.actual, None
        if a and a["reloj"]:
            GLib.source_remove(a["reloj"])
        return a

    def quitar(self):
        a = self.soltar()
        if a:
            decir({"quitar": a["id"]})
            self.negar(a)

    def vencer(self):
        self.actual["reloj"] = 0
        self.quitar()
        return False

    @staticmethod
    def negar(a):
        if a["inv"]:
            a["inv"].return_dbus_error("org.bluez.Error.Rejected", "Rechazado")

    def respuesta(self, r):
        if not self.actual or r.get("id") != self.actual["id"]:
            return
        a = self.soltar()
        texto = str(r.get("texto", ""))
        if a["tipo"] == "mostrar":
            if not r.get("ok"):
                self.bus.call(BLUEZ, a["ruta"], APARATO, "CancelPairing", None, None, 0, 5000, None, None)
        elif not r.get("ok"):
            self.negar(a)
        elif a["tipo"] == "pin":
            a["inv"].return_value(GLib.Variant("(s)", (texto,)))
        elif a["tipo"] == "clave":
            if texto.isascii() and texto.isdigit() and len(texto) <= 6:
                a["inv"].return_value(GLib.Variant("(u)", (int(texto),)))
            else:
                self.negar(a)
        else:
            a["inv"].return_value(None)

    def cambio(self, bus, quien, ruta, interfaz, senal, args):
        _, nuevo, _ = args.unpack()
        if nuevo.get("Paired"):
            # Ya lo acepto el usuario: que se reconecte solo, sin volver a preguntar.
            self.poner(ruta, APARATO, "Trusted", GLib.Variant("b", True))
        a = self.actual
        if a and a["ruta"] == ruta and a["tipo"] == "mostrar" and (nuevo.get("Paired") or nuevo.get("Connected") is False):
            self.quitar()


def main():
    bucle = GLib.MainLoop()
    agente = Agente(Gio.bus_get_sync(Gio.BusType.SYSTEM, None))
    entrada = Gio.DataInputStream.new(GioUnix.InputStream.new(0, False))

    def leido(e, res):
        try:
            linea, _ = e.read_line_finish_utf8(res)
        except GLib.Error:
            linea = None
        if linea is None:
            bucle.quit()
            return
        try:
            agente.respuesta(json.loads(linea))
        except ValueError:
            pass
        e.read_line_async(GLib.PRIORITY_DEFAULT, None, leido)

    entrada.read_line_async(GLib.PRIORITY_DEFAULT, None, leido)
    bucle.run()


if __name__ == "__main__":
    main()
