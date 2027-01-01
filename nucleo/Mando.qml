import QtQuick
import Quickshell.Io

// IpcHandler que ademas oye el Canal de los atajos. Se usa igual.
IpcHandler {
    id: mando
    Component.onCompleted: Canal.entra(mando)
    Component.onDestruction: Canal.sale(mando)
}
