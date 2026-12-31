import QtQuick
import QtQuick.Effects
import qs.nucleo

// Barra para valores de 0 a `maximo` (volumen, brillo...), estilo osu!:
// riel delgado (contorno), relleno delgado hasta la agarradera, y agarradera en pildora
// de ancho fijo que se desliza. Al pasar el raton la agarradera brilla y se aclara, y
// aparece el porcentaje junto al cursor: sobre el riel, el valor que quedaria con un clic ahi;
// sobre la agarradera o arrastrando, el valor actual.
// Rueda del raton: pasos de 5 % con inercia (girar rapido avanza mas).
// Extras: rastro al bajar, agarradera que se aprieta y rebota, marcas de paso con teclas,
// zona de peligro (p. ej. volumen > 100 %), silenciado rayado, pico retenido del medidor,
// numero que rueda en el globo y rebote al topar en los extremos.
Item {
    id: deslizador

    property real valor: 0
    property real maximo: 1
    property bool habilitado: true
    property bool apagado: false   // p. ej. silenciado: se ve en gris
    property bool rueda: true      // false: la rueda pasa de largo (p. ej. para desplazar la lista)
    property real nivel: -1        // medidor opcional (0..1) dentro del riel
    property color tono: Tema.azul
    property bool mostrarValor: true
    property bool resaltar: false  // fuerza el estado "raton encima" (para la paleta)
    property bool pildora: true    // agarradera del tamano del interruptor pildora (ajustes de osu!); false: la delgada de antes
    // Valor predeterminado o recomendado (NaN: ninguno). Como en Ajuste: un puntito en el riel
    // en esa posicion y, cuando el valor esta ahi, una linea blanca dentro de la agarradera.
    property real predeterminado: NaN
    readonly property bool tienePredeterminado: !isNaN(predeterminado)
    property bool mostrarPredeterminado: true   // false: sin marca (el doble clic sigue funcionando)
    // Zona de peligro: arriba de este valor (NaN: sin zona) el riel se tine y el color pasa a
    // `tonoPeligro` (p. ej. volumen con maximo 1.5 y peligro 1).
    property real peligro: NaN
    property color tonoPeligro: Tema.naranja
    readonly property bool enPeligro: !isNaN(peligro) && valor > peligro + maximo * 0.001
    property color tonoActual: enPeligro ? tonoPeligro : tono
    Behavior on tonoActual { Tinte {} }
    readonly property bool enPredeterminado: tienePredeterminado && Math.abs(valor - predeterminado) < maximo * 0.005
    signal movido(real valor)

    // Seleccion: un clic lo selecciona y se controla con h/l o flechas (5 %, con Shift 1 %).
    // Se suelta con Esc, con un clic en otro lado o al pasar el raton sobre otro deslizador.
    readonly property bool esDeslizador: true
    readonly property bool seleccionado: activeFocus
    activeFocusOnTab: true
    // El activo va encima de sus vecinos (para que su porcentaje no quede atras).
    z: area.containsMouse || area.pressed ? 60 : (activo ? 50 : 0)   // el que tiene el raton gana

    function soltar() {
        // Devuelve el foco a la raiz de foco (la tarjeta del panel), si la hay.
        for (let p = parent; p; p = p.parent) {
            if (p.raizFoco === true) { p.forceActiveFocus(); return; }
        }
        focus = false;
    }
    // Con zona de peligro los pasos son de 5 % de 1, no del maximo.
    readonly property real unidad: isNaN(peligro) ? maximo : 1
    // Rueda y teclas se detienen en el limite: para entrar a la zona hay que insistir.
    function frenar(desde, hasta) {
        return !isNaN(peligro) && desde < peligro - 0.0001 && hasta > peligro ? peligro : hasta;
    }
    function mover(paso) {
        const v = frenar(valor, valor + paso * unidad);
        if ((v < 0 && valor <= 0) || (v > maximo && valor >= maximo)) { topar(v < 0 ? -1 : 1); return; }
        deslizador.movido(Math.max(0, Math.min(maximo, v)));
    }
    // Rebote contra la orilla al intentar pasar de 0 o del maximo.
    function topar(lado) {
        empuje.empujar(lado * 260);
    }
    Keys.onPressed: e => {
        const paso = (e.modifiers & Qt.ShiftModifier) ? 0.01 : 0.05;
        if (e.key === Qt.Key_H || e.key === Qt.Key_Left || e.key === Qt.Key_Down) { mover(-paso); mostrarMarcas(); e.accepted = true; }
        else if (e.key === Qt.Key_L || e.key === Qt.Key_Right || e.key === Qt.Key_Up) { mover(paso); mostrarMarcas(); e.accepted = true; }
        else if (e.key === Qt.Key_Escape) { soltar(); e.accepted = true; }
    }

    implicitWidth: 240
    implicitHeight: pildora ? Tema.altoPildora + 4 : 24
    opacity: habilitado ? 1 : 0.4

    readonly property real fraccion: Math.max(0, Math.min(1, valor / maximo))
    // Lo que se dibuja sigue al valor con animacion (al arrastrar, con teclas, rueda o ↺).
    // Arrastrando va casi pegado al cursor.
    readonly property real fraccionVista: Math.max(0, Math.min(1, sigue.valor))
    Resorte { id: sigue; meta: deslizador.fraccion; tipo: "seco"; respuesta: area.pressed ? 0.12 : 0.24 }
    readonly property bool activo: resaltar || seleccionado || area.containsMouse || area.pressed
    readonly property color colorRelleno: apagado ? Tema.borde : (pildora ? tonoActual : (activo ? Qt.lighter(tonoActual, 1.18) : tonoActual))
    // Pildora: la agarradera se aclara casi a blanco con el raton encima (como el interruptor).
    readonly property color colorAgarradera: pildora && !apagado && (area.containsMouse || area.pressed || seleccionado)
        ? Qt.lighter(tonoActual, 1.6) : colorRelleno

    // Agarradera: pildora de ancho fijo; en 0 % pegada a la izquierda, en 100 % a la derecha.
    readonly property real anchoAgarradera: pildora ? Tema.anchoPildora : 34
    readonly property real altoAgarradera: pildora ? Tema.altoPildora : 12
    readonly property real recorrido: width - anchoAgarradera

    // El valor que corresponde a una x del deslizador (lo que pondria un clic ahi).
    function valorEn(x) {
        const f = (x - anchoAgarradera / 2) / recorrido;
        let v = Math.max(0, Math.min(1, f)) * maximo;
        // Iman: cerca del predeterminado (3 % del recorrido) se pega a el.
        if (tienePredeterminado && Math.abs(v - predeterminado) < maximo * 0.03) v = predeterminado;
        return v;
    }
    function poner(x) { deslizador.movido(valorEn(x)); }
    function texto(v) {
        // Con zona de peligro el maximo pasa de 100 %: se muestra el valor real (p. ej. 120%).
        return Math.round((isNaN(peligro) ? v / maximo : v) * 100) + "%";
    }
    // Cursor sobre el riel (no sobre la agarradera) y sin arrastrar: el globo dice a donde iria.
    readonly property real xCursor: area.mouseX - 4
    readonly property bool sobreRiel: area.containsMouse && !area.pressed
        && (xCursor < agarradera.x - 2 || xCursor > agarradera.x + agarradera.width + 2)
    // Al llegar al predeterminado, un pulso: un aro que sale de la agarradera y se desvanece.
    property bool listo: false
    Component.onCompleted: listo = true
    onEnPredeterminadoChanged: if (enPredeterminado && listo && mostrarPredeterminado) pulso.restart()

    // Rastro: al bajar, el relleno anterior se queda un instante (tenue) y luego alcanza.
    readonly property real fraccionRastro: rastro.valor
    Resorte { id: rastro; meta: deslizador.fraccion; tipo: "largo" }

    // Pico retenido del medidor: sube con el nivel y baja despacio.
    property real pico: 0
    onNivelChanged: if (nivel > pico) { bajaPico.stop(); pico = nivel; retenPico.restart(); }
    Timer { id: retenPico; interval: 700; onTriggered: bajaPico.start() }
    NumberAnimation { id: bajaPico; target: deslizador; property: "pico"; to: 0; duration: Movimiento.ms(900); easing.type: Easing.InQuad }

    // Marcas de paso (cada 5 %): aparecen al usar las teclas y se desvanecen.
    property real opacidadMarcas: 0
    Behavior on opacidadMarcas { Fundido {} }
    function mostrarMarcas() { opacidadMarcas = 1; ocultarMarcas.restart(); }
    Timer { id: ocultarMarcas; interval: 900; onTriggered: deslizador.opacidadMarcas = 0 }

    // Inercia de la rueda: cada muesca da un impulso; si llegan seguidas, el impulso crece.
    // Lleva su propia cuenta (`destinoRueda`): el valor real puede tardar en actualizarse.
    property real velocidad: 0
    property real destinoRueda: 0
    property double ultimaRueda: 0
    function empujar(dir) {
        const ahora = Date.now();
        const seguidas = ahora - ultimaRueda < 90;
        ultimaRueda = ahora;
        if (!inercia.running) destinoRueda = valor;
        if (velocidad * dir < 0) velocidad = 0;      // cambio de sentido: frena en seco
        velocidad += dir * 0.01 * unidad * (seguidas ? 1.6 : 1);
        inercia.start();
    }
    function detenerRueda() { velocidad = 0; inercia.stop(); }
    Timer {
        id: inercia
        interval: 16
        repeat: true
        onTriggered: {
            const d = deslizador;
            const libre = d.destinoRueda + d.velocidad;
            const v = Math.max(0, Math.min(d.maximo, d.frenar(d.destinoRueda, libre)));
            d.destinoRueda = v;
            d.movido(v);
            if (v !== libre) {
                d.topar(d.velocidad < 0 ? -1 : 1);
                d.detenerRueda();
                return;
            }
            d.velocidad *= 0.8;
            if (Math.abs(d.velocidad) < d.unidad * 0.0005) d.detenerRueda();
        }
    }

    // Riel: solo contorno
    Rectangle {
        id: riel
        anchors.verticalCenter: parent.verticalCenter
        x: 2
        width: parent.width - 4
        height: 4
        radius: height / 2
        color: deslizador.pildora ? Tema.alfa(Tema.fondo, 0.85) : "transparent"
        border.width: deslizador.pildora ? 0 : 1
        border.color: Tema.alfa(deslizador.apagado ? Tema.borde : deslizador.tono, deslizador.activo ? 0.7 : 0.45)
        Behavior on border.color { Tinte {} }

        // Zona de peligro: el tramo de arriba de `peligro` tenido.
        Rectangle {
            visible: !isNaN(deslizador.peligro)
            readonly property real inicio: deslizador.recorrido * deslizador.peligro / deslizador.maximo + deslizador.anchoAgarradera / 2 - riel.x
            x: inicio
            width: parent.width - inicio
            height: parent.height
            radius: height / 2
            color: Tema.alfa(deslizador.tonoPeligro, 0.35)
        }
        // Rastro (debajo del relleno): solo se ve al bajar.
        Rectangle {
            height: parent.height
            radius: height / 2
            width: deslizador.recorrido * Math.max(0, Math.min(1, deslizador.fraccionRastro)) + deslizador.anchoAgarradera / 2 - riel.x
            color: Tema.alfa(Qt.lighter(deslizador.tonoActual, 1.3), deslizador.apagado ? 0.15 : 0.45)
        }
        // Relleno delgado: del inicio hasta el centro de la agarradera.
        Rectangle {
            height: parent.height
            radius: height / 2
            width: agarradera.x + agarradera.width / 2 - riel.x
            color: deslizador.colorRelleno
            Behavior on color { Tinte {} }
        }
        // Pico retenido del medidor
        Rectangle {
            visible: deslizador.nivel >= 0 && deslizador.pico > 0.01
            x: 1.5 + (parent.width - 3) * Math.min(1, deslizador.pico) - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 10
            radius: 1
            color: Qt.lighter(deslizador.tono, 1.6)
            z: 1
        }

        // Medidor (p. ej. nivel del microfono)
        Rectangle {
            visible: deslizador.nivel >= 0
            x: 1.5
            anchors.verticalCenter: parent.verticalCenter
            height: Math.max(1, parent.height - 3)
            radius: height / 2
            width: (parent.width - 3) * Math.min(1, Math.max(0, deslizador.nivel))
            // Debajo del relleno, en un tono claro del mismo color (no verde).
            z: -1
            color: Tema.alfa(Qt.lighter(deslizador.tono, 1.5), 0.45)
            Behavior on width { NumberAnimation { duration: Movimiento.ms(60) } }
        }
    }

    // Marcas de paso cada 5 % (con las teclas)
    Repeater {
        model: Math.round(deslizador.maximo / (0.05 * deslizador.unidad)) + 1
        Rectangle {
            required property int index
            x: deslizador.recorrido * index * 0.05 * deslizador.unidad / deslizador.maximo + deslizador.anchoAgarradera / 2 - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: index % 4 === 0 ? 10 : 6
            radius: 1
            color: Tema.alfa(Tema.texto, 0.35)
            opacity: deslizador.opacidadMarcas
        }
    }

    Rectangle {
        id: aro
        anchors.centerIn: agarradera
        width: agarradera.width
        height: agarradera.height
        radius: height / 2
        color: "transparent"
        border.width: 2
        border.color: Qt.lighter(deslizador.tonoActual, 1.4)
        opacity: 0
        z: 2
        ParallelAnimation {
            id: pulso
            NumberAnimation { target: aro; property: "scale"; from: 1; to: 1.6; duration: Movimiento.ms(420); easing.type: Easing.OutCubic }
            NumberAnimation { target: aro; property: "opacity"; from: 0.9; to: 0; duration: Movimiento.ms(420); easing.type: Easing.OutQuad }
        }
    }

    // Agarradera con brillo
    Rectangle {
        id: agarradera
        anchors.verticalCenter: parent.verticalCenter
        x: deslizador.recorrido * deslizador.fraccionVista
        width: deslizador.anchoAgarradera
        height: deslizador.altoAgarradera
        radius: height / 2
        color: deslizador.colorAgarradera
        Behavior on color { Tinte {} }

        // Se aprieta al presionar y rebota al soltar; rebota de lado al topar.
        transform: [
            Scale { origin.x: agarradera.width / 2; origin.y: agarradera.height / 2; xScale: 1 - 0.1 * apriete.valor; yScale: 1 - 0.18 * apriete.valor },
            Translate { x: empuje.valor }
        ]
        // Silenciado: rayas diagonales como cinta de precaucion.
        Item {
            visible: deslizador.apagado
            anchors.fill: parent
            anchors.leftMargin: height / 2 - 2
            anchors.rightMargin: height / 2 - 2
            anchors.topMargin: 2
            anchors.bottomMargin: 2
            clip: true
            Repeater {
                model: 12
                Rectangle {
                    required property int index
                    x: index * 7 - 10
                    y: -4
                    width: 3
                    height: agarradera.height + 8
                    rotation: 30
                    color: Tema.alfa(Tema.fondo, 0.45)
                }
            }
        }

        layer.enabled: !deslizador.pildora
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: deslizador.tono
            shadowBlur: 0.6
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
            shadowOpacity: deslizador.activo && !deslizador.apagado ? 0.9 : 0
            Behavior on shadowOpacity { Fundido {} }
        }
    }

    Resorte { id: apriete; meta: area.pressed ? 1 : 0; respuesta: area.pressed ? 0.15 : 0.3; freno: area.pressed ? 0.9 : 0.42 }
    Resorte { id: empuje; meta: 0; tipo: "vivo" }
    Resorte { id: acuesta; meta: deslizador.enPredeterminado ? 1 : 0; tipo: "vivo" }

    // Marca del predeterminado: circulo en el riel; cuando el valor llega ahi
    // se acuesta y se ensancha (ovalo horizontal blanco dentro de la agarradera).
    Rectangle {
        id: marca
        visible: deslizador.tienePredeterminado && deslizador.mostrarPredeterminado
        z: 1
        readonly property bool acostada: deslizador.enPredeterminado
        readonly property real centro: deslizador.recorrido * Math.max(0, Math.min(1, deslizador.predeterminado / deslizador.maximo))
                                       + deslizador.anchoAgarradera / 2
        readonly property bool sobreRelleno: centro < agarradera.x + agarradera.width / 2
        x: centro - width / 2
        y: (deslizador.height - height) / 2
        width: 6 + (deslizador.anchoAgarradera * 0.35 - 6) * acuesta.valor
        height: 6 - acuesta.valor
        radius: Math.min(width, height) / 2
        color: acostada ? Qt.rgba(1, 1, 1, 0.92)
                        : (sobreRelleno ? Qt.darker(deslizador.tono, 2.2) : Tema.alfa(Tema.texto, 0.6))
        Behavior on color { Tinte {} }
    }

    // Porcentaje junto al cursor
    Globo {
        visible: deslizador.mostrarValor && deslizador.activo
        x: Math.max(0, Math.min(deslizador.width - width,
                   (area.containsMouse || area.pressed ? area.mouseX - 4 : agarradera.x + agarradera.width / 2) - width / 2))
        texto: deslizador.texto(deslizador.sobreRiel ? deslizador.valorEn(deslizador.xCursor) : deslizador.valor)
        rodar: true
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        enabled: deslizador.habilitado
        cursorShape: Qt.PointingHandCursor
        // Tras el doble clic el boton sigue apretado: un temblor del raton no debe mover el valor.
        property bool repuesto: false
        onPressed: m => { repuesto = false; deslizador.detenerRueda(); deslizador.forceActiveFocus(); deslizador.poner(m.x - 4); }
        // Doble clic: regresa al predeterminado (solo si esta habilitado y tiene uno).
        onDoubleClicked: if (deslizador.habilitado && deslizador.tienePredeterminado) { repuesto = true; deslizador.movido(deslizador.predeterminado); }
        onContainsMouseChanged: {
            // Pasar sobre otro deslizador suelta el que estaba seleccionado.
            const otro = deslizador.Window.activeFocusItem;
            if (containsMouse && otro && otro !== deslizador && otro.esDeslizador === true) otro.soltar();
        }
        property bool topado: false
        onPositionChanged: m => {
            if (!pressed || repuesto) return;
            deslizador.poner(m.x - 4);
            // Arrastrar mas alla de la orilla: un rebote (una vez por salida).
            const fuera = m.x < -6 || m.x > width + 6;
            if (fuera && !topado) deslizador.topar(m.x < 0 ? -1 : 1);
            topado = fuera;
        }
        onWheel: r => {
            if (!deslizador.rueda || Date.now() - Paneles.rodado < 400) { r.accepted = false; return; }
            deslizador.empujar(r.angleDelta.y > 0 ? 1 : -1);
        }
    }
    Connections { target: deslizador; function onMovido(v) { Sonidos.mueve(v / deslizador.maximo); } }
}
