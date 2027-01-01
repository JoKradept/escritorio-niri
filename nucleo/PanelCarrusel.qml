import QtQuick
import qs.nucleo

// Base de las tarjetas del carrusel de osu! (Panel.cs, MIT): lomo de color, cuerpo con degradado, triangulos,
// orilla que brilla al estar `activa` y luces que se suman encima. La usan TarjetaImagen, TarjetaGrupo y Subtarjeta;
// lo que se le pone adentro queda entre el fondo y las luces. Medidas comprobadas contra su dibujo real.
Item {
    id: panel

    property bool activa: false
    property real pestana: 0                // ancho del lomo
    property color lomo: "#ffffff"
    property color desde: Tema.superficie   // el cuerpo, de izquierda a derecha
    property color hasta: Tema.fondoMedio
    property color tinte: "transparent"     // sobre el cuerpo, de la izquierda a nada
    property real tinteAncho: 1
    property color orilla: "#4ebfff"        // brillo de la orilla
    property color brillo: "#ffffff"        // luz de la derecha; late una vez por segundo entre `compas`
    property int compas: 1
    property bool velada: false             // sombra en diagonal para leer sobre una foto
    property Image foto: null
    property real acerca: 1
    property Image dibujo: null
    property rect lugar                     // del dibujo, dentro del cuerpo
    property real triCuantos: 0             // por cada 100 de ancho
    property real triEscala: 1
    property real triGrosor: 0.02
    property real triVelocidad: 1
    property color triTono: "transparent"
    property bool triVertical: false
    property string semilla: ""
    readonly property alias encima: sobre.hovered
    default property alias contenido: dentro.data
    signal pulsada

    implicitWidth: 420
    implicitHeight: 45

    // Todo el panel, tambien sobre lo que lleve adentro.
    HoverHandler { id: sobre }
    Ritmo { id: ritmo; activo: panel.visible && (panel.triCuantos > 0 || panel.activa) && (panel.Window.window?.visible ?? false) }
    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -6
        fragmentShader: Qt.resolvedUrl("sombras/panel2.frag.qsb")
        readonly property vector2d tamano: Qt.vector2d(panel.width, panel.height)
        readonly property real pestana: panel.pestana
        readonly property real difuso: panel.activa ? 2 : 4
        readonly property real baja: panel.activa ? 0 : 1
        readonly property real velada: panel.velada ? 1 : 0
        readonly property real tinteAncho: panel.tinteAncho
        readonly property vector2d recorte: {       // la llena sin deformarse
            const f = panel.foto;
            if (!f || f.status !== Image.Ready) return Qt.vector2d(0, 0);
            const r = (panel.width - panel.pestana) / panel.height / (f.implicitWidth / Math.max(1, f.implicitHeight) || 1);
            return r > 1 ? Qt.vector2d(1 / panel.acerca, 1 / r / panel.acerca) : Qt.vector2d(r / panel.acerca, 1 / panel.acerca);
        }
        readonly property vector4d lugar: Qt.vector4d(panel.lugar.x + panel.lugar.width / 2, panel.lugar.y + panel.lugar.height / 2, panel.lugar.width, panel.lugar.height)
        readonly property color lomo: panel.lomo
        readonly property color desde: panel.desde
        readonly property color hasta: panel.hasta
        property color tinte: panel.tinte
        property color orilla: panel.activa ? Tema.alfa(panel.orilla, 0.8) : "#33000000"
        property color triTono: panel.triTono
        Behavior on tinte { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
        Behavior on triTono { ColorAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutQuint } }
        Behavior on orilla { ColorAnimation { duration: Movimiento.ms(400); easing.type: Easing.OutQuint } }
        // Lo que no se ve no mira el ancho: al rodar cambia en cada cuadro.
        readonly property vector4d tri: panel.triCuantos <= 0 ? Qt.vector4d(0, 1, 0, 0) : Qt.vector4d(Math.floor(panel.triCuantos * (panel.width - panel.pestana) / 100), panel.triEscala, panel.triGrosor, panel.triVelocidad)
        readonly property real triVertical: panel.triVertical ? 1 : 0
        readonly property real semilla: { let s = 7; for (const c of panel.semilla) s = (s * 31 + c.charCodeAt(0)) % 6007; return s / 1000; }
        readonly property real t: ritmo.t / 1000 % 3600
        readonly property var foto: panel.foto ?? nada
        readonly property var dibujo: panel.dibujo ?? nada
        Image { id: nada; visible: false }
    }
    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { destella.restart(); panel.pulsada(); }
    }
    Item { id: dentro; anchors.fill: parent }
    ShaderEffect {
        id: luces
        anchors.fill: parent
        visible: raton.a > 0 || prendida > 0 || destello > 0
        fragmentShader: Qt.resolvedUrl("sombras/luces.frag.qsb")
        readonly property vector2d tamano: visible ? Qt.vector2d(width, height) : Qt.vector2d(1, 1)
        property color raton: Tema.alfa(Tema.azul, panel.encima ? 0.1 : 0)
        Behavior on raton { ColorAnimation { duration: Movimiento.ms(panel.encima ? 100 : 1000); easing.type: Easing.OutQuint } }
        readonly property color brillo: panel.brillo
        property real prendida: panel.activa ? 1 : 0
        Behavior on prendida { NumberAnimation { duration: Movimiento.ms(panel.activa ? 100 : 200); easing.type: Easing.OutQuint } }
        // Sube en 40 ms y baja en un segundo, que es el pulso de osu! sin musica.
        readonly property real elegida: {
            if (prendida <= 0) return 0;
            const t = ritmo.t % (1000 * panel.compas), x = t < 40 ? t / 40 : Math.min(1, (t - 40) / 1000), y = x * (2 - x);
            return prendida * (t < 40 ? 0.4 + 0.4 * y : 0.8 - 0.4 * y);
        }
        property real destello: 0
        NumberAnimation on destello { id: destella; running: false; from: 0.4; to: 0; duration: Movimiento.ms(1000); easing.type: Easing.OutQuint }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    readonly property real inclinacion: 0
    readonly property real radio: 10
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, panel, () => { panel.pulsada(); })
    Enfoque {}
}
