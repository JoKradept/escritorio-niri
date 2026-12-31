import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "util.js" as Util

// Las aplicaciones con sonido, juntas por app: [{ clave, nodos, suena }]. Primero las que
// estan sonando al abrir; despues nadie cambia de lugar.
Scope {
    id: flujos

    property var apps: []
    property bool lista: false
    readonly property var nodos: Pipewire.nodes.values.filter(n => n.audio !== null && n.isSink && n.isStream && n.name !== "escritorio-sonidos")
    readonly property var enlaces: Pipewire.linkGroups.values
    readonly property var sonando: enlaces.filter(e => e.source && e.state === PwLinkState.Active).map(e => e.source.id)

    onNodosChanged: apps = Util.porApp(nodos, sonando, apps.map(a => a.clave))
    // PipeWire tarda un instante en decir que esta sonando.
    Timer { interval: 50; running: true; onTriggered: { flujos.apps = Util.porApp(flujos.nodos, flujos.sonando, []); flujos.lista = true; } }

    // Sin esto PipeWire no manda volumen, silencio ni si un flujo esta sonando.
    PwObjectTracker { objects: flujos.nodos.concat(flujos.enlaces) }
}
