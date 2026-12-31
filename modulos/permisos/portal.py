#!/usr/bin/env python3
"""Portal propio: compartir pantalla (aqui) y elegir archivos (archivos.py).

Para compartir pregunta en la UI que mostrar y le pide la captura a niri.

Atiende org.freedesktop.impl.portal.ScreenCast; niri da la captura por org.gnome.Mutter.ScreenCast.
"""
import json, os, subprocess, sys, time
import gi
from gi.repository import Gio, GLib
sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
import archivos
from comun import Pregunta

NOMBRE = os.environ.get("ESCRITORIO_PORTAL") or "org.freedesktop.impl.portal.desktop.escritorio"
RUTA = "/org/freedesktop/portal/desktop"
IFAZ = "org.freedesktop.impl.portal."
MUTTER = "org.gnome.Mutter.ScreenCast"
PANTALLA, VENTANA = 1, 2
BIEN, CANCELADO, MAL = 0, 1, 2
CURSOR = {1: 0, 2: 1, 4: 2}     # portal -> mutter: oculto, dibujado, aparte
XML = """<node><interface name='org.freedesktop.impl.portal.ScreenCast'>
<method name='CreateSession'><arg type='o' direction='in'/><arg type='o' direction='in'/><arg type='s' direction='in'/><arg type='a{sv}' direction='in'/>
<arg type='u' direction='out'/><arg type='a{sv}' direction='out'/></method>
<method name='SelectSources'><arg type='o' direction='in'/><arg type='o' direction='in'/><arg type='s' direction='in'/><arg type='a{sv}' direction='in'/>
<arg type='u' direction='out'/><arg type='a{sv}' direction='out'/></method>
<method name='Start'><arg type='o' direction='in'/><arg type='o' direction='in'/><arg type='s' direction='in'/><arg type='s' direction='in'/><arg type='a{sv}' direction='in'/>
<arg type='u' direction='out'/><arg type='a{sv}' direction='out'/></method>
<property name='AvailableSourceTypes' type='u' access='read'/><property name='AvailableCursorModes' type='u' access='read'/><property name='version' type='u' access='read'/>
</interface><interface name='org.freedesktop.impl.portal.Session'><method name='Close'/><signal name='Closed'/><property name='version' type='u' access='read'/></interface>
<interface name='org.freedesktop.impl.portal.Request'><method name='Close'/></interface></node>"""
INFO = {i.name: i for i in Gio.DBusNodeInfo.new_for_xml(XML).interfaces}


def niri(que):
    return json.loads(subprocess.run(["niri", "msg", "--json", que], capture_output=True, text=True, timeout=5).stdout)


def fuentes(tipos):
    pantallas, ventanas = [], []
    if tipos & PANTALLA:
        for puerto, s in sorted(niri("outputs").items()):
            if s["logical"]:
                m = s["modes"][s["current_mode"]]
                pantallas.append({"id": puerto, "puerto": puerto, "detalle": f"{s['make']} {s['model']} · {m['width']} × {m['height']}"})
    if tipos & VENTANA:
        ventanas = [{"id": str(w["id"]), "titulo": w["title"] or w["app_id"] or "Sin título", "app": w["app_id"] or ""}
                    for w in niri("windows")]
    return pantallas, ventanas


def ya_elegida(app):
    """La pantalla que se acaba de elegir en el dialogo de grabar, o None. Sirve una vez, 10 s y solo al grabador."""
    ruta = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), "escritorio-grabar-pantalla")
    if app and "gpu" not in app:
        return None
    try:
        with open(ruta) as f:
            edad, puerto = time.time() - os.fstat(f.fileno()).st_mtime, f.read().strip()
        os.unlink(ruta)
    except OSError:
        return None
    return puerto if edad < 10 else None


def nombre_app(app_id):
    if not app_id:
        return ""
    try:
        return Gio.DesktopAppInfo.new(app_id + ".desktop").get_name()
    except (TypeError, AttributeError):
        return app_id


class Sesion:
    def __init__(self, bus, ruta, app):
        self.bus, self.ruta, self.app = bus, ruta, app
        self.opciones, self.pregunta, self.inv, self.mutter, self.subs, self.espera = {}, None, None, None, [], 0
        self.registro = bus.register_object(ruta, INFO[IFAZ + "Session"], self.metodo, lambda *_: GLib.Variant("u", 1), None)

    def metodo(self, bus, quien, ruta, interfaz, nombre, args, inv):
        inv.return_value(None)
        self.cerrar(avisar=False)

    def llamar(self, ruta, interfaz, metodo, args=None):
        r = self.bus.call_sync(MUTTER, ruta, interfaz, metodo, args, None, 0, 5000, None)
        return r.unpack() if r else ()

    # ---- empezar
    def empezar(self, inv, handle):
        self.inv = inv
        self.pedido = self.bus.register_object(handle, INFO[IFAZ + "Request"], self.cancelado, None, None)
        tipos = self.opciones.get("types", PANTALLA)
        pantallas, ventanas = fuentes(tipos)
        puerto = ya_elegida(self.app)
        if puerto in {p["id"] for p in pantallas}:
            return self.grabar(["m:" + puerto], False)
        guardado = self.opciones.get("restore_data")
        if guardado and guardado[0] == "escritorio" and guardado[1] == 1:
            ids = [i for i in guardado[2] if i in {"m:" + p["id"] for p in pantallas}]
            if ids and len(ids) == len(guardado[2]):
                return self.grabar(ids, True)
        self.pregunta = Pregunta({"tipo": "pantalla", "app": nombre_app(self.app), "varias": bool(self.opciones.get("multiple")),
                                  "recordar": self.opciones.get("persist_mode", 0) > 0,
                                  "pantallas": pantallas, "ventanas": ventanas}, self.elegido)

    def cancelado(self, bus, quien, ruta, interfaz, nombre, args, inv):
        inv.return_value(None)
        if self.pregunta:
            self.pregunta.quitar()
            self.pregunta = None
        self.contestar(CANCELADO)

    def elegido(self, r):
        self.pregunta = None
        if not r or not r.get("ok") or not r.get("elegidas"):
            return self.contestar(CANCELADO if r else MAL)
        self.grabar(r["elegidas"], bool(r.get("recordar")))

    def contestar(self, codigo, datos=None):
        if self.espera:
            GLib.source_remove(self.espera)
            self.espera = 0
        inv, self.inv = self.inv, None
        if not inv:
            return
        self.bus.unregister_object(self.pedido)
        inv.return_value(GLib.Variant("(ua{sv})", (codigo, datos or {})))

    # ---- captura
    def grabar(self, ids, recordar):
        self.ids, self.recordar, self.corrientes, self.nodos = ids, recordar, [], {}
        cursor = GLib.Variant("u", CURSOR.get(self.opciones.get("cursor_mode", 1), 0))
        try:
            self.mutter = self.llamar("/org/gnome/Mutter/ScreenCast", MUTTER, "CreateSession", GLib.Variant("(a{sv})", ({},)))[0]
            self.oir(self.mutter, MUTTER + ".Session", "Closed", lambda *_: self.cerrar())
            for i in ids:
                que, valor = i.split(":", 1)
                if que == "m":
                    c = self.llamar(self.mutter, MUTTER + ".Session", "RecordMonitor", GLib.Variant("(sa{sv})", (valor, {"cursor-mode": cursor})))[0]
                else:
                    c = self.llamar(self.mutter, MUTTER + ".Session", "RecordWindow",
                                    GLib.Variant("(a{sv})", ({"window-id": GLib.Variant("t", int(valor)), "cursor-mode": cursor},)))[0]
                self.corrientes.append(c)
                self.oir(c, MUTTER + ".Stream", "PipeWireStreamAdded", self.nodo)
            self.espera = GLib.timeout_add_seconds(8, self.tarde)
            self.llamar(self.mutter, MUTTER + ".Session", "Start")
        except GLib.Error as e:
            print("niri no dio la captura:", e.message, flush=True)
            self.contestar(MAL)
            self.cerrar()

    def oir(self, ruta, interfaz, senal, cb):
        self.subs.append(self.bus.signal_subscribe(MUTTER, interfaz, senal, ruta, None, 0, cb))

    def tarde(self):
        self.espera = 0
        self.contestar(MAL)
        self.cerrar()
        return False

    def nodo(self, bus, quien, ruta, interfaz, senal, args):
        self.nodos[ruta] = args.unpack()[0]
        if len(self.nodos) < len(self.corrientes):
            return
        salida = []
        for i, c in zip(self.ids, self.corrientes):
            p = {"source_type": GLib.Variant("u", PANTALLA if i.startswith("m:") else VENTANA)}
            try:
                datos = self.bus.call_sync(MUTTER, c, "org.freedesktop.DBus.Properties", "Get",
                                           GLib.Variant("(ss)", (MUTTER + ".Stream", "Parameters")), None, 0, 2000, None).unpack()[0]
                for k in ("position", "size"):
                    if k in datos:
                        p[k] = GLib.Variant("(ii)", tuple(datos[k]))
            except GLib.Error:
                pass
            salida.append((self.nodos[c], p))
        r = {"streams": GLib.Variant("a(ua{sv})", salida)}
        # Solo se recuerdan pantallas: el numero de una ventana no dura.
        if self.recordar and self.opciones.get("persist_mode", 0) > 0 and all(i.startswith("m:") for i in self.ids):
            r["persist_mode"] = GLib.Variant("u", self.opciones["persist_mode"])
            r["restore_data"] = GLib.Variant("(suv)", ("escritorio", 1, GLib.Variant("as", self.ids)))
        self.contestar(BIEN, r)

    def cerrar(self, avisar=True):
        if self.ruta not in sesiones:
            return
        del sesiones[self.ruta]
        if self.pregunta:
            self.pregunta.quitar()
        self.contestar(CANCELADO)
        for s in self.subs:
            self.bus.signal_unsubscribe(s)
        if self.mutter:
            try:
                self.llamar(self.mutter, MUTTER + ".Session", "Stop")
            except GLib.Error:
                pass
        if avisar:
            self.bus.emit_signal(None, self.ruta, IFAZ + "Session", "Closed", None)
        self.bus.unregister_object(self.registro)


sesiones = {}


def metodo(bus, quien, ruta, interfaz, nombre, args, inv):
    a = args.unpack()
    if nombre == "CreateSession":
        sesiones[a[1]] = Sesion(bus, a[1], a[2])
        return inv.return_value(GLib.Variant("(ua{sv})", (BIEN, {})))
    s = sesiones.get(a[1])
    if not s:
        return inv.return_value(GLib.Variant("(ua{sv})", (MAL, {})))
    if nombre == "SelectSources":
        s.opciones = a[3]
        return inv.return_value(GLib.Variant("(ua{sv})", (BIEN, {})))
    try:
        s.empezar(inv, a[0])
    except Exception as e:
        print("no se pudo empezar:", e, flush=True)
        s.contestar(MAL)


PROPS = {"AvailableSourceTypes": PANTALLA | VENTANA, "AvailableCursorModes": 7, "version": 5}


def main():
    bucle = GLib.MainLoop()
    bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    bus.register_object(RUTA, INFO[IFAZ + "ScreenCast"], metodo, lambda b, q, r, i, p: GLib.Variant("u", PROPS[p]), None)
    archivos.registrar(bus, RUTA, INFO[IFAZ + "Request"])
    Gio.bus_own_name_on_connection(bus, NOMBRE, 0, None, lambda *_: bucle.quit())
    # D-Bus lo deja vivo al cerrar la sesion, con el NIRI_SOCKET de un niri que ya no existe. Termina con niri y
    # la siguiente peticion abre uno nuevo.
    visto = []
    Gio.bus_watch_name_on_connection(bus, MUTTER, 0, lambda *_: visto.append(1), lambda *_: visto and bucle.quit())
    bucle.run()


main()
