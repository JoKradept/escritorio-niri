import QtQuick
import qs.nucleo

// Pie del juego: Atras, los tres botones y la galleta, que abre la aplicacion elegida.
Item {
    id: pie
    property var v
    property var datos
    property var cerrar
    property bool opciones: false
    onOpcionesChanged: if (!opciones) datos.notaDiseno = ""
    height: 50

    transform: Translate { y: entra.corrida }
    Llegada { id: entra; distancia: 50; dura: 500 }
    Component.onCompleted: entra.entrar(0)

    Rectangle { anchors.fill: parent; color: Tema.fondo }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    BotonVolver { x: 19.5; y: -11.5; activeFocusOnTab: false; onPulsado: pie.cerrar() }
    Row {
        x: 304
        y: -15
        spacing: 7
        BotonPie { texto: "Favoritas"; icono: "󰋑"; tono: "#b2ff66"; activeFocusOnTab: false; activo: pie.v.coleccion === "favoritas"; onPulsado: { pie.v.coleccion = activo ? "" : "favoritas"; pie.v.enfocar(); } }
        BotonPie { texto: "Apagar"; icono: "󰐥"; tono: "#66ccff"; activeFocusOnTab: false; onPulsado: Paneles.abrir("apagar") }
        BotonPie { texto: "Opciones"; icono: "󰒓"; tono: "#8c66ff"; activeFocusOnTab: false; activo: pie.opciones; onPulsado: pie.opciones = !pie.opciones }
    }

    Opciones { x: 556; dueno: pie }

    Logo {
        lado: 187
        visible: !Paneles.galletaFuera
        x: parent.width - 76.5 - lado / 2
        y: 14 - lado / 2
        onPulsado: pie.v.abrir()
    }
}
