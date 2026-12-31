import QtQuick
import qs.nucleo

// Boton chico de restablecer (↺ morado, como en la configuracion de osu!). Va junto a la
// etiqueta de un ajuste y se muestra solo si el valor no es el predeterminado.
Item {
    id: restablecer

    property bool activo: true          // false: invisible y sin clic, pero ocupa su lugar
    property color tono: Tema.morado
    signal pulsado

    implicitWidth: 16
    implicitHeight: 16
    // Al aparecer crece de 75 % a 100 % y la flecha gira 90 grados hasta su lugar. Al irse solo
    // se desvanece.
    opacity: activo ? 1 : 0
    Behavior on opacity { Fundido {} }
    onActivoChanged: if (activo) { llega.saltar(1); llega.arrancar(); }
    Resorte { id: llega; meta: 0; respuesta: 0.24; freno: 0.6 }
    Resorte { id: gira; meta: area.pressed ? -90 : area.containsMouse ? -30 : 0; tipo: "vivo" }
    Resorte { id: crece; meta: area.pressed ? 0.85 : area.containsMouse ? 1.12 : 1; tipo: "vivo" }
    scale: (1 - 0.25 * llega.valor) * crece.valor

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Tema.alfa(restablecer.tono, area.containsMouse ? 0.6 : 0.38)
        Behavior on color { Tinte {} }
    }
    Icono {
        id: flecha
        anchors.centerIn: parent
        text: "\uf0e2"        // flecha en sentido contrario al reloj (deshacer), como osu!
        tam: "chico"
        tono: area.containsMouse ? Qt.lighter(restablecer.tono, 1.8) : Qt.lighter(restablecer.tono, 1.75)
        scale: 0.7
        rotation: -90 * llega.valor + gira.valor
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: restablecer.activo
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: restablecer.pulsado()
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, restablecer, () => { restablecer.pulsado(); })
    Enfoque {}
}
