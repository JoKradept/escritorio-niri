import QtQuick
import qs.nucleo

// Perilla del panel de Super+A: se ve apagada mientras no se sabe su valor.
Perilla {
    id: perilla

    property bool listo: true           // false: aun no se sabe su valor

    anchoEtiqueta: 200
    enabled: listo
    opacity: listo ? 1 : 0.4
}
