pragma Singleton

import QtQuick
import Quickshell
import qs.nucleo
import "kdl.js" as Kdl

// Lo que vale cada ajuste de un aparato ("touchpad.tap"): lo elegido, lo de tu config.kdl o lo de niri.
Singleton {
    function enNiri(clave) { const [a, nodo] = clave.split("."); return "input." + Kdl.SECCIONES[a] + "." + nodo; }
    function fabrica(clave, deNiri) { return NiriAjustes.base(enNiri(clave), deNiri); }
    function valor(clave, deNiri) { return Preferencias.leer(clave, fabrica(clave, deNiri)); }
    function poner(clave, deNiri, v) { Preferencias.poner(clave, v === fabrica(clave, deNiri) ? undefined : v); }
}
