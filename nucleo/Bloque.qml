import QtQuick
import QtQuick.Layouts

// Los Apartados que un modulo aporta a los ajustes (ver Secciones), uno debajo de otro.
ColumnLayout {
    id: bloque
    property string nombre: ""
    property string grupo: ""
    property var lateral: null          // la barra donde esta puesto
    property Component pie: null        // fijo abajo, siempre a la vista (p. ej. confirmar cambios)
    // Si el buscador escondio todo lo suyo, no debe ocupar lugar.
    readonly property bool hay: Array.from(bloque.children).some(a => a.esApartado === true && a.coincide)
    signal aceptar                      // Enter en el buscador

    spacing: 0
}
