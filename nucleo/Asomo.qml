import QtQuick
import qs.nucleo

// Boton que se asoma por detras de un borde de su padre (`lado`), como el ↺ de los ajustes
// de osu!: escondido debajo del padre y, con `mostrar`, se desliza hacia afuera.
// Poner como hijo directo del elemento del que sale (queda detras con z: -1).
Item {
    id: asomo

    property bool mostrar: true
    property string icono: "󰑓"
    property string lado: "derecha"    // o "izquierda"
    property bool girar: icono === "󰑓" // el icono gira con el raton (solo tiene sentido en el ↺)
    readonly property bool izquierda: lado === "izquierda"
    property real ancho: 22            // parte que queda a la vista
    property real radio: Tema.radioForma
    property real solape: Math.max(14, radio + 3)   // parte escondida: mas que el redondeo del padre
    property real margen: 0            // separacion arriba y abajo respecto al padre
    property color tono: Qt.lighter(Tema.superficie2, 1.12)
    property real inclinacion: Tema.inclinacion
    signal pulsado

    readonly property real anchoTotal: ancho + solape
    // Sale con un poco de rebote; el solape tapa lo que se pasa.
    Resorte { id: sale; meta: asomo.mostrar ? 1 : 0; respuesta: 0.3; freno: asomo.mostrar ? 0.62 : 1 }
    x: izquierda ? -ancho * sale.valor : parent.width - solape - ancho * (1 - sale.valor)
    y: margen
    width: anchoTotal
    height: parent.height - 2 * margen
    z: -1
    opacity: Math.max(0, Math.min(1, sale.valor * 2))

    Forma {
        inclinacion: asomo.inclinacion
        anchors.fill: parent
        radius: asomo.radio
        // Recto del lado escondido: si no, su redondeo se ve en la esquina redonda del padre.
        topLeftRadius: asomo.izquierda ? asomo.radio : 0
        bottomLeftRadius: topLeftRadius
        topRightRadius: asomo.izquierda ? 0 : asomo.radio
        bottomRightRadius: topRightRadius
        color: area.pressed ? Qt.darker(asomo.tono, 1.1)
                            : (area.containsMouse ? Qt.lighter(asomo.tono, 1.15) : asomo.tono)
        Behavior on color { Tinte {} }
    }
    Icono {
        // centrado en la parte visible
        x: (asomo.izquierda ? 0 : asomo.solape) + (asomo.ancho - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        text: asomo.icono
        tam: "chico"
        rotation: gira.valor
        Resorte { id: gira; meta: !asomo.girar ? 0 : area.pressed ? -120 : (area.containsMouse ? -45 : 0); tipo: "vivo" }
        scale: crece.valor
        Resorte { id: crece; meta: area.pressed ? 0.85 : area.containsMouse ? 1.15 : 1; tipo: "vivo" }
        tono: Tema.texto
    }
    Suena { target: area }
    MouseArea {
        id: area
        x: asomo.izquierda ? 0 : asomo.solape
        width: asomo.ancho
        height: parent.height
        enabled: asomo.mostrar
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: asomo.pulsado()
    }
}
