import QtQuick
import qs.nucleo

// El numerito rosa de la esquina de un boton de la barra; brinca cuando cambia.
Rectangle {
    id: numerito
    property int cuenta: 0
    visible: cuenta > 0
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 3
    width: Math.max(height, cifra.implicitWidth + 8)
    height: 16
    radius: 8
    color: Tema.rosa
    Apriete { id: brinco; objetivo: numerito }
    onCuentaChanged: if (cuenta > 0) brinco.brincar()
    Texto {
        id: cifra
        anchors.centerIn: parent
        text: numerito.cuenta > 99 ? "99+" : numerito.cuenta
        tipo: "codigo"
        tono: "#ffffff"
    }
}
