import QtQuick
import qs.nucleo

// Fondo de tarjeta (paneles, letreros): paralelogramo oscuro con borde.
// El contenido se pone encima; quien la usa decide los margenes.
// Sin `tono`: relieve de dos capas como los botones con relieve (afuera degradado, claro
// abajo), como las ventanas diagonales de osu!. Con `tono`: borde solido de ese color.
Forma {
    id: tarjeta
    property color tono: Tema.superficie2   // color del borde
    property bool degradado: false          // relieve de dos capas (opcional)
    radius: Tema.radio
    color: Tema.alfa(Tema.fondo, 0.97)
    border.width: degradado || tono === Tema.superficie2 ? 0 : 2   // sin tono: sin borde
    border.color: tono

    // Capa de afuera del relieve (como Boton relieve): degradado normal arriba y claro abajo;
    // la tarjeta queda adentro con un hueco y radio = radio de afuera - hueco.
    Relieve {
        visible: tarjeta.degradado
        z: -1
        anchors.fill: parent
        anchors.margins: -Tema.huecoRelieve
        radius: tarjeta.radius + Tema.huecoRelieve
        inclinacion: 0          // ya hereda la inclinacion de la tarjeta
    }
}
