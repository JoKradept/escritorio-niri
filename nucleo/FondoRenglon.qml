import QtQuick
import qs.nucleo

// Fondo de un control de los ajustes de osu! (FormControlBackground): con el raton encima se
// oscurece hacia arriba y le sale la orilla; con el teclado, orilla brillante; al cambiar, un destello.
Rectangle {
    id: fondo
    property bool encima: false
    property bool enfocado: false
    function destello() { brillo.restart(); }

    radius: 5
    border.width: 2
    border.color: enfocado ? Tema.acento : encima ? Tema.renglonOrilla : Tema.alfa(Tema.renglon, 0)
    Behavior on border.color { Tinte {} }
    gradient: Gradient {
        GradientStop { position: 0; color: fondo.encima || fondo.enfocado ? Tema.fondo : Tema.renglon; Behavior on color { Tinte {} } }
        GradientStop { position: 1; color: fondo.encima || fondo.enfocado ? Tema.renglonEncima : Tema.renglon; Behavior on color { Tinte {} } }
    }
    Rectangle {
        id: luz
        anchors.fill: parent
        radius: parent.radius
        opacity: 0
        gradient: Gradient {
            GradientStop { position: 0; color: Tema.alfa(Tema.renglonOrilla, 0) }
            GradientStop { position: 1; color: Tema.alfa(Tema.renglonOrilla, 0.6) }
        }
        NumberAnimation { id: brillo; target: luz; property: "opacity"; from: 1; to: 0; duration: Movimiento.ms(800); easing.type: Easing.OutQuint }
    }
}
