import QtQuick
import qs.nucleo

// Rango con dos agarraderas sobre un degradado, como "Estrellas de dificultad" de osu!.
// Arrastrar una agarradera la mueve; arrastrar en medio mueve las dos; un clic afuera trae la
// mas cercana. Doble clic en una agarradera la regresa a su extremo. Teclas h/l o flechas.
FocusScope {
    id: rango

    property string etiqueta: ""
    property string unidad: ""              // se dice en la burbuja: "8,5 estrellas"
    property real minimo: 0
    property real maximo: 10
    property real desde: minimo
    property real hasta: maximo
    property real paso: 0.1
    property int decimales: 1
    property bool sinTope: true             // al maximo se muestra ∞
    // [valor, color] en orden. El de fabrica es el de las estrellas de osu!.
    property var colores: [[0, "#4290fb"], [1.25, "#4fc0ff"], [2, "#4fffd5"], [2.5, "#7cff4f"], [3.3, "#f6f05c"],
                           [4.2, "#ff8068"], [4.9, "#ff4e6f"], [5.8, "#c645b8"], [6.7, "#6563de"], [7.7, "#18158e"], [9, "#000000"]]
    signal movido(real desde, real hasta)

    readonly property real tramo: maximo - minimo
    readonly property real k: Tema.inclinacion
    readonly property real anchoAgarre: 34.8
    readonly property real util: Math.max(1, pista.width - anchoAgarre)

    implicitWidth: 300
    implicitHeight: 30
    activeFocusOnTab: true

    function colorEn(v) {
        const c = colores;
        if (v <= c[0][0]) return Qt.color(c[0][1]);
        for (let i = 1; i < c.length; i++) {
            if (v > c[i][0]) continue;
            const a = Qt.color(c[i - 1][1]), b = Qt.color(c[i][1]);
            const t = (v - c[i - 1][0]) / (c[i][0] - c[i - 1][0]);
            return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
        }
        return Qt.color(c[c.length - 1][1]);
    }
    function decir(v) { return sinTope && v >= maximo ? "∞" : v.toFixed(decimales).replace(".", ","); }
    function redondear(v) { return Number((Math.round((v - minimo) / paso) * paso + minimo).toFixed(6)); }
    // cual: 0 la de la izquierda, 1 la de la derecha. No se cruzan.
    function poner(cual, v) {
        v = redondear(v);
        if (cual === 0) movido(Math.max(minimo, Math.min(hasta, v)), hasta);
        else movido(desde, Math.min(maximo, Math.max(desde, v)));
    }

    property int ultima: 1                  // la que mueven las teclas
    Keys.onPressed: e => {
        const d = e.key === Qt.Key_L || e.key === Qt.Key_Right ? 1 : e.key === Qt.Key_H || e.key === Qt.Key_Left ? -1 : 0;
        if (d === 0) return;
        poner(ultima, (ultima ? hasta : desde) + d * paso);
        e.accepted = true;
    }

    // Lo que se ve persigue al valor; arrastrando va casi pegado al cursor.
    readonly property real vistaDesde: Math.max(0, sigueDesde.valor)
    readonly property real vistaHasta: Math.min(1, sigueHasta.valor)
    Resorte { id: sigueDesde; meta: (rango.desde - rango.minimo) / rango.tramo; tipo: "seco"; respuesta: area.pressed ? 0.1 : 0.24 }
    Resorte { id: sigueHasta; meta: (rango.hasta - rango.minimo) / rango.tramo; tipo: "seco"; respuesta: area.pressed ? 0.1 : 0.24 }
    readonly property real xDesde: util * vistaDesde
    readonly property real xHasta: util * vistaHasta

    // Fondo, con la etiqueta a la izquierda
    Forma {
        anchors.fill: parent
        radius: 5
        color: Tema.superficie
    }
    Texto {
        id: titulo
        visible: rango.etiqueta !== ""
        x: 15
        anchors.verticalCenter: parent.verticalCenter
        text: rango.etiqueta
        font.pixelSize: Tema.letraOsu(16)
        font.weight: Font.Bold
        font.letterSpacing: -0.4
        tono: Tema.texto
    }

    Item {
        id: pista
        x: titulo.visible ? titulo.x + titulo.implicitWidth + 9 : 0
        width: rango.width - x
        height: rango.height

        Forma {
            anchors.fill: parent
            radius: 5
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0000; color: rango.colorEn(rango.minimo + rango.tramo * 0.0000) }
                GradientStop { position: 0.0625; color: rango.colorEn(rango.minimo + rango.tramo * 0.0625) }
                GradientStop { position: 0.1250; color: rango.colorEn(rango.minimo + rango.tramo * 0.1250) }
                GradientStop { position: 0.1875; color: rango.colorEn(rango.minimo + rango.tramo * 0.1875) }
                GradientStop { position: 0.2500; color: rango.colorEn(rango.minimo + rango.tramo * 0.2500) }
                GradientStop { position: 0.3125; color: rango.colorEn(rango.minimo + rango.tramo * 0.3125) }
                GradientStop { position: 0.3750; color: rango.colorEn(rango.minimo + rango.tramo * 0.3750) }
                GradientStop { position: 0.4375; color: rango.colorEn(rango.minimo + rango.tramo * 0.4375) }
                GradientStop { position: 0.5000; color: rango.colorEn(rango.minimo + rango.tramo * 0.5000) }
                GradientStop { position: 0.5625; color: rango.colorEn(rango.minimo + rango.tramo * 0.5625) }
                GradientStop { position: 0.6250; color: rango.colorEn(rango.minimo + rango.tramo * 0.6250) }
                GradientStop { position: 0.6875; color: rango.colorEn(rango.minimo + rango.tramo * 0.6875) }
                GradientStop { position: 0.7500; color: rango.colorEn(rango.minimo + rango.tramo * 0.7500) }
                GradientStop { position: 0.8125; color: rango.colorEn(rango.minimo + rango.tramo * 0.8125) }
                GradientStop { position: 0.8750; color: rango.colorEn(rango.minimo + rango.tramo * 0.8750) }
                GradientStop { position: 0.9375; color: rango.colorEn(rango.minimo + rango.tramo * 0.9375) }
                GradientStop { position: 1.0000; color: rango.colorEn(rango.minimo + rango.tramo * 1.0000) }
            }
        }
        Forma {
            x: rango.xDesde
            width: rango.xHasta + rango.anchoAgarre - x
            height: parent.height
            radius: 5
            color: "#5c666666"
        }
        // Arriba, lo del rango un poco apagado con gris; aqui, lo de afuera del rango casi negro; terminan debajo de las agarraderas.
        Forma {
            width: rango.xDesde + rango.anchoAgarre / 2
            height: parent.height
            radius: 5
            color: "#b30d0d0d"
        }
        Forma {
            x: rango.xHasta + rango.anchoAgarre / 2
            width: parent.width - x
            height: parent.height
            radius: 5
            color: "#c2242424"
        }

        Repeater {
            model: 2
            Item {
                id: agarre
                required property int index
                readonly property real valor: index ? rango.hasta : rango.desde
                // Los casi negros se ponen grises para que se distinga la agarradera.
                readonly property color tono: { const c = rango.colorEn(valor); return c.hslLightness < 0.3 ? "#444444" : c; }
                readonly property bool encima: area.cual === index
                x: index ? rango.xHasta : rango.xDesde
                width: rango.anchoAgarre
                height: pista.height
                Sombra { anchors.fill: parent; radio: 5; difuso: 20; tono: "#33000000" }
                Forma {
                    anchors.fill: parent
                    radius: 5
                    // Los tonos casi negros se aclaran un poco para que se distinga la agarradera.
                    color: agarre.encima ? Tema.claro(agarre.tono, 0.1) : agarre.tono
                    Behavior on color { Tinte {} }
                }
                Contador {
                    id: cifra
                    anchors.centerIn: parent
                    texto: rango.decir(agarre.valor)
                    peso: Font.Bold
                    tam: Tema.letraOsu(16)
                    tono: agarre.tono.hslLightness < 0.3 ? "#ffffff" : agarre.tono.r < 0.5 && agarre.tono.g < 0.5 ? "#ffd966" : "#bf000000"
                }
                Globo {
                    visible: agarre.encima && area.modo !== 2
                    arriba: true
                    rodar: true
                    texto: rango.decir(agarre.valor) + (rango.unidad ? " " + rango.unidad : "")
                }
            }
        }

        // Contorno del rango elegido
        Forma {
            x: rango.xDesde
            width: rango.xHasta + rango.anchoAgarre - x
            height: parent.height
            radius: 5
            color: "transparent"
            border.width: 2
            border.color: Tema.azul
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            property int modo: -1           // 0 y 1: esa agarradera; 2: las dos
            property real agarrado: 0       // donde se tomo, para que no brinque
            property real ancho: 0
            readonly property int cual: pressed ? (modo === 2 ? -1 : modo) : containsMouse ? sobre(local(mouseX, mouseY)) : -1

            function local(x, y) { return x + rango.k * (y - height / 2); }    // la pista esta inclinada
            // Encimadas, a cada una le toca su lado de la mitad: siempre se pueden separar.
            function sobre(x) {
                const mitad = (rango.xDesde + rango.xHasta + rango.anchoAgarre) / 2;
                if (x < mitad) return x >= rango.xDesde && x < rango.xDesde + rango.anchoAgarre ? 0 : -1;
                return x >= rango.xHasta && x < rango.xHasta + rango.anchoAgarre ? 1 : -1;
            }
            function valorEn(x) { return rango.minimo + rango.tramo * x / rango.util; }

            property bool repuesto: false   // tras el doble clic, un temblor no debe moverla
            onPressed: m => {
                repuesto = false;
                rango.forceActiveFocus();
                const x = local(m.x, m.y), s = sobre(x);
                if (s >= 0) modo = s;
                else if (x > rango.xDesde && x < rango.xHasta) modo = 2;
                else modo = x < rango.xDesde ? 0 : 1;
                if (modo < 2) rango.ultima = modo;
                ancho = rango.hasta - rango.desde;
                agarrado = s >= 0 || modo === 2 ? x - (modo === 1 ? rango.xHasta : rango.xDesde)
                                                : 0.5 * rango.anchoAgarre;
                if (s < 0 && modo < 2) rango.poner(modo, valorEn(x - agarrado));
            }
            onPositionChanged: m => {
                if (!pressed || repuesto) return;
                const v = valorEn(local(m.x, m.y) - agarrado);
                if (modo < 2) { rango.poner(modo, v); return; }
                const d = Math.max(rango.minimo, Math.min(rango.maximo - ancho, rango.redondear(v)));
                rango.movido(d, Number((d + ancho).toFixed(6)));
            }
            onDoubleClicked: m => {
                const s = sobre(local(m.x, m.y));
                if (s < 0) return;
                repuesto = true;
                rango.poner(s, s ? rango.maximo : rango.minimo);
            }
        }
    }
}
