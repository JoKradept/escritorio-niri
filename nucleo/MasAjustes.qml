import QtQuick
import qs.nucleo

// Ultimo renglon de una ventanita: lo detallado se cambia en su seccion de Super+O.
Renglon {
    property string seccion: ""
    icono: "󰒓"
    texto: "Más ajustes"
    onPulsada: Secciones.abrir(seccion)
}
