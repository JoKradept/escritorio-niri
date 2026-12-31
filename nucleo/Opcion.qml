import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila elegible como un mod del Mod Select de osu!:
//   [ tramo del icono (hexagono) | cuerpo con titulo y descripcion ]
// Dos paralelogramos: el de toda la fila (oscuro, se ve como el tramo del icono) y el cuerpo
// encima a partir de `anchoFicha` (mas claro); la division queda en diagonal.
// Elegida: tramo del icono en tono oscuro del color y cuerpo solido del color; el texto se
// vuelve claro u oscuro segun el tono (Tema.sobre). `codigo` va chico dentro del hexagono.
Item {
    id: opcion

    property string icono: ""
    property string codigo: ""
    property string texto: ""
    property string detalle: ""
    property bool elegida: false
    property color tono: Tema.acento
    property real radio: Tema.radioForma
    property alias accesorios: accesorios.data
    // Animacion al elegirla (configurable para comparar; por defecto como osu!).
    // Por defecto en tres tiempos, como osu!: avanza poco y lento, da un salto rapido y
    // termina lento. `salto` es la fraccion del tiempo que dura el salto (mas chico = mas rapido).
    property int duracionMovimiento: 500
    property int curvaMovimiento: Easing.BezierSpline
    property real salto: 0.07
    // tramosLineales: el arranque y la llegada a velocidad constante (sin curva).
    property bool tramosLineales: true
    // frenarAntes: el arranque sale rapido y va frenando hasta llegar al salto.
    property bool frenarAntes: true
    readonly property var bezierMovimiento: {
        const a = 0.35, b = a + salto;      // el salto va de t=a a t=b
        const inicio = frenarAntes ? [a * 0.12, 0.08, a * 0.5, 0.12]
                     : (tramosLineales ? [a / 3, 0.04, a * 2 / 3, 0.08] : [a * 0.45, 0.0, a * 0.85, 0.06]);
        const fin = tramosLineales ? [b + (1 - b) / 3, 0.88 + 0.12 / 3, b + (1 - b) * 2 / 3, 0.88 + 0.24 / 3]
                                   : [b + (1 - b) * 0.25, 0.95, b + (1 - b) * 0.6, 1.0];
        return inicio.concat([a, 0.12,
                a + salto * 0.45, 0.24, b - salto * 0.45, 0.76, b, 0.88]).concat(fin).concat([1.0, 1.0]);
    }
    property int duracionColor: 300
    property int curvaColor: Easing.OutQuint
    signal pulsada
    onElegidaChanged: if (elegida) late.empujar(2)

    readonly property bool conIcono: icono !== ""
    // Al elegirla, el cuerpo se corre a la derecha (animado) y el tramo del icono crece.
    property real desplazamiento: 20
    readonly property real anchoFicha: (conIcono ? 74 : 0) + (elegida ? desplazamiento : 0)
    readonly property bool encima: area.containsMouse
    // natural: curva propia y continua (sin tirones entre tramos): sale y frena hasta casi
    // detenerse, se "teletransporta" con un salto suave y se asienta. Velocidad continua en
    // todo el recorrido, por eso no se siente forzada. false: usa curvaMovimiento.
    property bool natural: true
    // Con resorte (de fabrica): sale rapido, se pasa un poco y regresa; si se cambia de opinion a
    // medio camino, sigue desde ahi. false: las curvas de antes (modulo animaciones).
    property bool resorte: true
    Resorte { id: corre; meta: opcion.elegida ? 1 : 0; tipo: "vivo" }
    property int duracionNatural: 220
    property real origen: anchoFicha
    property real destino: anchoFicha
    property real avance: 1
    function curvaNatural(t) {
        const suave = x => { x = Math.max(0, Math.min(1, x)); return x * x * x * (x * (6 * x - 15) + 10); };
        const frenar = x => { x = Math.max(0, Math.min(1, x)); return 1 - Math.pow(1 - x, 3); };
        // En 220 ms: acercamiento ~80 ms, salto ~60 ms, asentarse ~120 ms (se traslapan).
        return 0.2 * frenar(t / 0.36)              // acercamiento que frena
             + 0.66 * suave((t - 0.27) / 0.27)     // salto
             + 0.14 * frenar((t - 0.45) / 0.55);   // asentarse
    }
    NumberAnimation { id: animNatural; target: opcion; property: "avance"; from: 0; to: 1; duration: Movimiento.ms(opcion.duracionNatural) }
    property bool lista: false             // al crearse no se anima (solo al elegir)
    Component.onCompleted: {
        origen = anchoFicha; destino = anchoFicha; lista = true;
        for (let p = parent; p; p = p.parent)
            if (p.recien !== undefined) { if (p.recien && conEntrada) llegada.entrar(llegada.lugarDe(opcion, "esOpcion")); break; }
    }

    // Entrada: desde la derecha, una tras otra segun su lugar entre las opciones vecinas.
    property bool conEntrada: true       // false: aparece quieta
    readonly property bool esOpcion: true
    readonly property real corrida: llegada.corrida
    transform: Translate { x: opcion.corrida }      // Seccion pone el suyo y suma `corrida`
    opacity: llegada.opacidad
    Llegada { id: llegada }
    onAnchoFichaChanged: if (natural) {
        if (!lista) { origen = anchoFicha; destino = anchoFicha; return; }
        origen = inicioCuerpo;
        destino = anchoFicha;
        animNatural.restart();
    }
    property real inicioCuerpo: resorte ? Math.max(0, (conIcono ? 74 : 0) + desplazamiento * corre.valor) : natural ? origen + (destino - origen) * curvaNatural(avance) : anchoFicha
    Behavior on inicioCuerpo {
        enabled: !opcion.natural && !opcion.resorte
        NumberAnimation { duration: Movimiento.ms(opcion.duracionMovimiento); easing.type: opcion.curvaMovimiento; easing.bezierCurve: opcion.bezierMovimiento }
    }
    readonly property color textoElegida: Tema.sobre(tono)
    readonly property color colorTexto: elegida ? textoElegida : Tema.texto

    Layout.fillWidth: true
    implicitHeight: 54

    property color colorFila: elegida ? Qt.darker(tono, encima ? 1.3 : 1.4) : (encima ? Tema.superficie : Tema.fondoAlto)
    property color colorCuerpo: elegida ? (encima ? Qt.lighter(tono, 1.06) : tono) : (encima ? Tema.superficie2 : Tema.superficie)
    Behavior on colorFila { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }
    Behavior on colorCuerpo { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }
    // El cuerpo no llega al final: deja esta franja oscura, como en osu!.
    readonly property real franja: 9

    // Relieve (medido en osu!) con los mismos dos colores de la opcion: arriba el oscuro del
    // tramo del simbolo y abajo exactamente el del cuerpo, que es el que domina.
    Forma {
        anchors.fill: parent
        radius: opcion.radio
        gradient: Gradient {
            GradientStop { position: 0.0; color: opcion.colorFila }
            GradientStop { position: 0.6; color: opcion.colorCuerpo }
            GradientStop { position: 1.0; color: opcion.colorCuerpo }
        }
    }
    // Toda la fila: se ve como el tramo del icono.
    Forma {
        anchors.fill: parent
        anchors.margins: Tema.huecoRelieve
        radius: Tema.radioDentro(opcion.radio, Tema.huecoRelieve)
        color: opcion.colorFila
    }
    // Cuerpo, encima, desde el final del tramo del icono. Ocupa todo el alto y tapa la orilla:
    // el relieve solo se ve en el tramo del simbolo y en la franja derecha.
    Forma {
        x: opcion.inicioCuerpo
        width: parent.width - x - opcion.franja
        height: parent.height
        radius: opcion.radio
        color: opcion.colorCuerpo
    }

    // Hexagono con el icono y el codigo
    Hexagono {
        visible: opcion.conIcono
        // Centrado en la parte oscura (su ancho a media altura es inicioCuerpo).
        x: (opcion.inicioCuerpo - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 46
        height: 34
        // El hexagono crece con el raton y brinca al quedar elegida.
        scale: late.valor
        Resorte { id: late; meta: area.pressed ? 0.9 : opcion.encima ? 1.08 : 1; tipo: "vivo" }
        grosor: 1.5
        relleno: opcion.elegida ? Qt.darker(opcion.tono, 2.1) : Tema.alfa(Qt.darker(opcion.tono, 2.1), 0)
        borde: opcion.elegida ? Tema.alfa(Tema.texto, 0) : Tema.alfa(Tema.texto, 0.35)
        Behavior on relleno { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }
        Behavior on borde { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }

        Icono {
            anchors.horizontalCenter: parent.horizontalCenter
            y: opcion.codigo !== "" ? 3 : (parent.height - height) / 2
            text: opcion.icono
            tam: "normal"
            tono: opcion.elegida ? Qt.lighter(opcion.tono, 1.2) : Tema.alfa(Tema.texto, 0.6)
            Behavior on tono { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }
        }
        Texto {
            visible: opcion.codigo !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            text: opcion.codigo
            tipo: "codigo"
            font.pixelSize: 7
            tono: opcion.elegida ? Qt.lighter(opcion.tono, 1.2) : Tema.alfa(Tema.texto, 0.45)
            Behavior on tono { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }
        }
    }

    Suena { target: area }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: opcion.pulsada()
    }

    RowLayout {
        x: opcion.inicioCuerpo + 16
        width: parent.width - x - 12 - opcion.franja
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Texto {
                id: titulo
                Layout.fillWidth: true
                text: opcion.texto
                tipo: "opcion"
                // Nombres largos (aparatos de audio, redes): letra chica y hasta dos renglones.
                TextMetrics { id: medida; text: opcion.texto; font.family: titulo.font.family; font.pixelSize: 17; font.weight: Font.Bold }
                readonly property bool largo: medida.advanceWidth > width + 1
                font.pixelSize: largo ? 13 : 17
                font.weight: Font.Bold
                wrapMode: largo ? Text.Wrap : Text.NoWrap
                maximumLineCount: 2
                lineHeight: 0.95
                elide: Text.ElideRight
                tono: opcion.colorTexto
                Behavior on tono { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }
            }
            Texto {
                visible: opcion.detalle !== ""
                Layout.fillWidth: true
                text: opcion.detalle
                tipo: "detalle"
                font.pixelSize: 12
                tono: Tema.alfa(opcion.colorTexto, 0.8)
                Behavior on tono { ColorAnimation { duration: Movimiento.ms(opcion.duracionColor); easing.type: opcion.curvaColor } }
            }
        }
        RowLayout { id: accesorios; spacing: 8 }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, opcion, () => { opcion.pulsada(); })
    Enfoque {}
}
