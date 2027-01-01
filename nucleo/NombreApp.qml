import QtQuick
import Quickshell
import Quickshell.Io
import "flujos.js" as Util

// Nombre legible de la app duena de un flujo (las anonimas se buscan por su proceso).
Scope {
    id: nombre
    property var nodo: null
    readonly property string pid: Util.pidAnonimo(nodo)
    readonly property string comando: pid !== "" ? proceso.text().trim() : ""
    readonly property string texto: comando !== "" ? comando : Util.nombre(nodo)
    FileView {
        id: proceso
        path: nombre.pid !== "" ? "/proc/" + nombre.pid + "/comm" : ""
        blockLoading: true
    }
}
