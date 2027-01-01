import QtQuick
import qs.nucleo

// Panel (o velo) dentro del lienzo de su pantalla (ver Lienzos). Va dentro de un Lanzador, en lugar de PanelWindow.
FocusScope {
    id: hoja

    required property var screen
    property int arriba: 0              // lo que deja libre para la barra
    property bool saliendo: false       // lo pone Lanzador al cerrar: ya no recibe raton ni teclado
    property bool sinTeclado: false     // otro panel esta encima
    property Item toca: hoja            // lo que recibe el raton; null: nada
    property bool difuso: false         // borroso lo de atras

    parent: Lienzos.de(screen)
    y: arriba
    width: screen?.width ?? 1
    height: (screen?.height ?? 1) - arriba
    enabled: !saliendo
    clip: true                          // que nada pinte sobre la barra
    // A la fuerza: la que se va todavia tiene el teclado.
    Component.onCompleted: { Lienzos.entra(hoja); if (!sinTeclado) forceActiveFocus(); }
    Component.onDestruction: Lienzos.sale(hoja)
}
