import QtQuick
import qs.nucleo

// Barra de arriba del menu cuando el modulo `barra` esta apagado. Con el prendido no se usa: la barra
// de tareas se queda arriba y muestra ella las categorias (Paneles.modos).
Item {
    id: cabecera
    property var v
    property var cerrar
    height: 42

    function ir(nombre) { cerrar(); Paneles.llamar(nombre, "alternar"); }

    FondoBarra { anchors.fill: parent }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    Row {
        x: 8
        BotonArriba { icono: "󰢻"; texto: "ajustes"; detalle: "cambia el escritorio a tu gusto"; atajo: Atajos.de("ajustes"); onPulsado: cabecera.ir("ajustes") }
        Item { width: 17; height: 1 }
        BotonArriba { icono: "󰚡"; texto: "volver al escritorio"; onPulsado: cabecera.cerrar() }
        Modos { lista: cabecera.v.modos; activo: cabecera.v.categoria; onElegido: x => cabecera.v.ponerCategoria(x) }
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 4
        height: parent.height
        BotonArriba { icono: "󰅌"; texto: "portapapeles"; detalle: "todo lo que has copiado"; atajo: Atajos.de("portapapeles"); onPulsado: cabecera.ir("portapapeles") }
        BotonArriba { icono: "󰄄"; texto: "grabar o capturar"; detalle: "video o foto de la pantalla"; atajo: Atajos.de("grabar"); onPulsado: cabecera.ir("grabar") }
        BotonArriba { icono: "󰝚"; texto: "audio"; detalle: "volumen, micrófono y brillo"; atajo: Atajos.de("audio"); onPulsado: cabecera.ir("audio") }
        Item { width: 24; height: 1 }
        Reloj { anchors.verticalCenter: parent.verticalCenter; conRotulo: true }
    }
}
