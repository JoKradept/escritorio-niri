#!/usr/bin/env python3
"""WiFi con NetworkManager, leido por D-Bus: lo mismo que la barra lee de iwd.
  nm.py            un JSON {dispositivo, encendido, estado, hotspot, hotspotNombre, redes: [{nombre, tipo, conectada, conocida, senal 0..4}]}
  nm.py --prueba   revisa la traduccion
`conocida` es el uuid de su conexion guardada, o "". Las acciones van por nmcli (Wifi.qml)."""
import json, sys

NM = "org.freedesktop.NetworkManager"


def tipo(flags, wpa, rsn):
    juntas = wpa | rsn
    if juntas & 0x200:
        return "8021x"
    if juntas & ~0x1800:            # 0x800 y 0x1000 son OWE: cifrada, pero sin contrasena
        return "psk"
    return "wep" if flags & 1 and not juntas else "open"


def traducir(objetos, perfiles):
    """objetos: {ruta: {interfaz: {propiedad: valor}}}; perfiles: {ssid: uuid} de las redes guardadas."""
    d = next(((r, o) for r, o in sorted(objetos.items()) if o.get(NM + ".Device", {}).get("DeviceType") == 2), None)
    general = next((o[NM] for o in objetos.values() if NM in o), {})
    if d is None:
        return {"dispositivo": "", "encendido": False, "estado": "", "hotspot": False, "hotspotNombre": "", "redes": []}
    base, radio = d[1][NM + ".Device"], d[1].get(NM + ".Device.Wireless", {})
    estado = base.get("State", 0)
    punto = lambda r: objetos.get(r, {}).get(NM + ".AccessPoint")
    nombre = lambda p: bytes(p.get("Ssid", [])).decode("utf-8", "replace")
    activo = radio.get("ActiveAccessPoint", "/")
    hotspot = radio.get("Mode") == 3 and estado == 100
    redes = {}
    for r in [] if hotspot else radio.get("AccessPoints", []):
        p = punto(r)
        if not p or not nombre(p):      # sin nombre: oculta
            continue
        fuerza = p.get("Strength", 0)
        x = {"nombre": nombre(p), "tipo": tipo(p.get("Flags", 0), p.get("WpaFlags", 0), p.get("RsnFlags", 0)), "conectada": r == activo and estado == 100,
             "conocida": perfiles.get(nombre(p), ""), "senal": 4 if fuerza >= 75 else 3 if fuerza >= 55 else 2 if fuerza >= 35 else 1 if fuerza >= 15 else 0, "_": fuerza}
        antes = redes.get(x["nombre"])      # una red con varias antenas sale una vez, con la que se usa o la mas fuerte
        if antes is None or (x["conectada"], fuerza) > (antes["conectada"], antes["_"]):
            redes[x["nombre"]] = x
    lista = sorted(redes.values(), key=lambda x: (not x["conectada"], -x["_"]))
    for x in lista:
        del x["_"]
    return {"dispositivo": base.get("Interface", ""), "encendido": general.get("WirelessEnabled", False) is True,
            "estado": "connected" if estado == 100 else "connecting" if 40 <= estado < 100 else "disconnected",
            "hotspot": hotspot, "hotspotNombre": nombre(punto(activo) or {}) if hotspot else "", "redes": lista}


def leer():
    from gi.repository import Gio, GLib
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)

    def pide(ruta, interfaz, metodo):
        return bus.call_sync(NM, ruta, interfaz, metodo, None, None, Gio.DBusCallFlags.NO_AUTO_START, 3000).unpack()[0]
    objetos, perfiles = pide("/org/freedesktop", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"), {}
    for ruta, o in objetos.items():
        if NM + ".Settings.Connection" in o:
            try:
                s = pide(ruta, NM + ".Settings.Connection", "GetSettings")
            except GLib.Error:          # la borraron mientras se leia
                continue
            w = s.get("802-11-wireless")
            if w and w.get("mode", "infrastructure") != "ap":
                perfiles[bytes(w.get("ssid", [])).decode("utf-8", "replace")] = s["connection"]["uuid"]
    return traducir(objetos, perfiles)


def prueba():
    ap = lambda n, f, **k: {NM + ".AccessPoint": {"Ssid": list(n.encode()), "Strength": f, **k}}
    o = {"/nm": {NM: {"WirelessEnabled": True}}, "/d": {NM + ".Device": {"DeviceType": 2, "State": 100, "Interface": "wlan0"},
         NM + ".Device.Wireless": {"Mode": 2, "ActiveAccessPoint": "/1", "AccessPoints": ["/1", "/2", "/3", "/4", "/5", "/ya no esta"]}},
         "/1": ap("Casa", 40, RsnFlags=0x188), "/2": ap("Casa", 90, RsnFlags=0x188), "/3": ap("Café", 60), "/4": ap("", 99), "/5": ap("Trabajo", 80, RsnFlags=0x200)}
    r = traducir(o, {"Casa": "u1"})
    assert [(x["nombre"], x["tipo"], x["conectada"], x["conocida"], x["senal"]) for x in r["redes"]] == \
        [("Casa", "psk", True, "u1", 2), ("Trabajo", "8021x", False, "", 4), ("Café", "open", False, "", 3)], r
    assert (r["dispositivo"], r["encendido"], r["estado"], r["hotspot"]) == ("wlan0", True, "connected", False)
    o["/d"][NM + ".Device.Wireless"]["Mode"] = 3
    r = traducir(o, {})
    assert r["hotspot"] and r["hotspotNombre"] == "Casa" and r["redes"] == []
    assert traducir({}, {})["dispositivo"] == "" and tipo(1, 0, 0) == "wep" and tipo(0, 0, 0x1000) == "open" and tipo(1, 0, 0x400) == "psk"
    print("bien")


if __name__ == "__main__":
    prueba() if sys.argv[1:] == ["--prueba"] else print(json.dumps(leer()))
