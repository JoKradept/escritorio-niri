import QtQuick

// Los colores que osu! saca de un tono (OverlayColourProvider). Tema trae los del menu (azul, 200) y en
// `Tema.panel` los de ajustes (morado, 255); `Tema.barra`, los de avisos y ventanitas de la barra (azul, 200).
QtObject {
    required property real tono
    function hsl(s, l) { return Qt.hsla(tono / 360, s, l, 1); }
    readonly property color fondoAlto: hsl(0.1, 0.1)        // Background6
    readonly property color fondo: hsl(0.1, 0.15)           // Background5
    readonly property color fondoMedio: hsl(0.1, 0.2)       // Background4
    readonly property color superficie: hsl(0.1, 0.25)      // Background3
    readonly property color superficie2: hsl(0.1, 0.3)      // Background2
    readonly property color borde: hsl(0.1, 0.4)            // Background1
    readonly property color textoTenue: hsl(0.1, 0.6)       // Foreground1
    readonly property color textoSuave: hsl(0.4, 0.8)       // Light1
    readonly property color contenido: hsl(0.4, 0.9)        // Content2
    readonly property color luz3: hsl(0.4, 0.7)             // Light3
    readonly property color orilla: hsl(0.4, 0.5)           // Light4
    readonly property color acento: hsl(1, 0.7)             // Highlight1
    readonly property color boton: hsl(0.6, 0.5)            // Colour3
    readonly property color oscuro2: hsl(0.2, 0.3)          // Dark2
    readonly property color oscuro3: hsl(0.2, 0.25)         // Dark3
    readonly property color oscuro4: hsl(0.2, 0.2)          // Dark4
    readonly property color renglon: Qt.darker(fondoMedio, 1.1)
}
