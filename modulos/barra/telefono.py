#!/usr/bin/env python3
"""Puente con KDE Connect (Telefono.qml). Una linea JSON por mensaje:
  sale   {"hay": true, "aparatos": [{id, nombre, emparejado, alcance, pide, espera, clave, carga, cargando, montado}]}
         {"error": "...", "id": "..."}      {"abrir": "/ruta"}
  entra  {"que": "enviar|texto|emparejar|aceptar|cancelar|desemparejar|sonar|montar|desmontar|archivos|mirar", "id", "urls", "texto"}
"""
import json, os, sys
from urllib.parse import unquote, urlparse
from gi.repository import Gio, GLib

KDE, RAIZ, IFAZ = "org.kde.kdeconnect", "/modules/kdeconnect", "org.kde.kdeconnect.daemon"
APARATO = "org.kde.kdeconnect.device"
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
ultimo = pendiente = None
SIMPLES = {"emparejar": "requestPairing", "aceptar": "acceptPairing", "cancelar": "cancelPairing", "desemparejar": "unpair"}


def decir(d):
    print(json.dumps(d, ensure_ascii=False), flush=True)


def ruta(id_, parte=""):
    return f"{RAIZ}/devices/{id_}" + (f"/{parte}" if parte else "")


def llamar(camino, ifaz, metodo, args=None, espera=3000):
    r = bus.call_sync(KDE, camino, ifaz, metodo, args, None, Gio.DBusCallFlags.NONE, espera, None).unpack()
    return r[0] if r else None


def props(camino, ifaz):
    try:
        return llamar(camino, "org.freedesktop.DBus.Properties", "GetAll", GLib.Variant("(s)", (ifaz,)))
    except GLib.Error:
        return {}


def montado(id_):
    try:
        return bool(llamar(ruta(id_, "sftp"), APARATO + ".sftp", "isMounted"))
    except GLib.Error:
        return False


def aparato(id_):
    p = props(ruta(id_), APARATO)
    llega, mio = p.get("isReachable", False), p.get("isPaired", False)
    b = props(ruta(id_, "battery"), APARATO + ".battery") if llega and mio else {}
    return {"id": id_, "nombre": p.get("name", id_), "emparejado": mio, "alcance": llega, "pide": p.get("isPairRequestedByPeer", False),
            "espera": p.get("isPairRequested", False), "clave": p.get("verificationKey", ""), "carga": b.get("charge", -1),
            "cargando": b.get("isCharging", False), "montado": llega and mio and montado(id_)}


def leer():
    """Lo que hay ahora; al pedirlo, D-Bus arranca a KDE Connect si no corria."""
    global ultimo, pendiente
    pendiente = None
    try:
        d = {"hay": True, "aparatos": [aparato(i) for i in llamar(RAIZ, IFAZ, "devices", GLib.Variant("(bb)", (False, False)), 10000)]}
    except GLib.Error:
        d = {"hay": False, "aparatos": []}
    if d != ultimo:
        ultimo = d
        decir(d)
    return False


def pronto(*_):
    global pendiente
    if pendiente is None:
        pendiente = GLib.timeout_add(150, leer)     # los cambios llegan en rafaga


def fallo(id_, e):
    if isinstance(e, GLib.Error):
        Gio.DBusError.strip_remote_error(e)
        e = e.message
    decir({"id": id_, "error": e})


def montar(id_, luego):
    """Tarda: el telefono abre su servidor y se monta con sshfs."""
    def listo(b, r):
        try:
            if not b.call_finish(r).unpack()[0]:
                fallo(id_, llamar(ruta(id_, "sftp"), APARATO + ".sftp", "getMountError") or "El teléfono no compartió sus archivos")
            elif luego:
                # mountPoint es la raiz del telefono; lo que se ve suele estar en una carpeta de adentro.
                carpetas = list((llamar(ruta(id_, "sftp"), APARATO + ".sftp", "getDirectories") or {}).keys())
                decir({"abrir": carpetas[0] if carpetas else llamar(ruta(id_, "sftp"), APARATO + ".sftp", "mountPoint")})
        except GLib.Error as e:
            fallo(id_, e)
        pronto()
    bus.call(KDE, ruta(id_, "sftp"), APARATO + ".sftp", "mountAndWait", None, None, Gio.DBusCallFlags.NONE, 40000, None, listo)


def atender(d):
    que, id_ = d.get("que"), str(d.get("id", ""))
    if que == "mirar":
        return leer()
    if not id_.replace("_", "").replace("-", "").isalnum():
        return
    if que in SIMPLES:
        llamar(ruta(id_), APARATO, SIMPLES[que])
    elif que == "sonar":
        llamar(ruta(id_, "findmyphone"), APARATO + ".findmyphone", "ring")
    elif que == "texto":
        llamar(ruta(id_, "share"), APARATO + ".share", "shareText", GLib.Variant("(s)", (d["texto"],)))
    elif que == "enviar":
        urls = d["urls"]
        for u in urls:
            p = urlparse(u)
            if p.scheme == "file" and not os.path.isfile(unquote(p.path)):
                return fallo(id_, "Las carpetas no se pueden enviar" if os.path.isdir(unquote(p.path)) else "Ese archivo ya no existe")
        llamar(ruta(id_, "share"), APARATO + ".share", "shareUrls", GLib.Variant("(as)", (urls,)))
    elif que == "desmontar":
        llamar(ruta(id_, "sftp"), APARATO + ".sftp", "unmount")
    elif que in ("montar", "archivos"):
        montar(id_, que == "archivos")
    pronto()


def entrada(canal, _c):
    linea = canal.readline()
    if not linea:
        sys.exit()
    try:
        d = json.loads(linea)
        atender(d)
    except GLib.Error as e:
        fallo(d.get("id", ""), e)
    except (ValueError, KeyError, TypeError) as e:
        print("telefono:", e, file=sys.stderr, flush=True)
    return True


def main():
    for ifaz in (IFAZ, APARATO, APARATO + ".battery", APARATO + ".sftp"):
        bus.signal_subscribe(KDE, ifaz, None, None, None, Gio.DBusSignalFlags.NONE, pronto)
    bus.signal_subscribe("org.freedesktop.DBus", "org.freedesktop.DBus", "NameOwnerChanged", None, KDE, Gio.DBusSignalFlags.NONE, pronto)
    # Recien instalado: aparece sin reiniciar la interfaz.
    bus.signal_subscribe("org.freedesktop.DBus", "org.freedesktop.DBus", "ActivatableServicesChanged", None, None, Gio.DBusSignalFlags.NONE, pronto)
    GLib.io_add_watch(GLib.IOChannel.unix_new(0), GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, entrada)
    leer()
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
