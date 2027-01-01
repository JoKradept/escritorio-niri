import QtQuick
import qs.nucleo

// La ventanita de la barra (TableroCuerpo) en el lienzo de su pantalla.
Hoja {
    id: hoja

    property alias ancla: cuerpo.ancla
    property alias contenido: cuerpo.contenido
    readonly property alias encima: cuerpo.encima
    signal cerrar

    toca: cuerpo.marco
    TableroCuerpo {
        id: cuerpo
        anchors.fill: parent
        saliendo: hoja.saliendo
        onCerrar: hoja.cerrar()
    }
}
