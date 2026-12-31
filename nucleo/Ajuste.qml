import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste con barra, como la configuracion de osu!:
//   [ Etiqueta / valor  |  barra que se llena hasta una agarradera gruesa ]  [↺]
// - La linea blanquita marca el valor predeterminado: alta dentro de la agarradera cuando el
//   valor es el predeterminado; si no, un puntito en la barra en esa posicion.
// - El boton ↺ asoma a la derecha cuando el valor no es el predeterminado.
// - Un clic la selecciona (borde del tono) y se controla con h/l o flechas (Shift: paso fino).
Item {
    id: ajuste

    property string etiqueta: ""
    property string palabras: ""            // otras palabras con las que la encuentra el buscador
    property real valor: 0
    property real minimo: 0
    property real maximo: 1
    property real predeterminado: NaN       // NaN: sin predeterminado (ni marca ni ↺)
    property real paso: (maximo - minimo) / 20
    property color tono: Tema.morado
    // Zona de peligro, igual que en Deslizador: arriba de este valor (NaN: sin zona) la barra va
    // tenida y el color pasa a `tonoPeligro`. La rueda y las teclas hacen una parada ahi.
    property real peligro: NaN
    property color tonoPeligro: Tema.naranja
    readonly property bool enPeligro: !isNaN(peligro) && valor > peligro + (maximo - minimo) * 0.001
    property color tonoActual: enPeligro ? tonoPeligro : tono
    Behavior on tonoActual { Tinte {} }
    function frenar(hasta) { return !isNaN(peligro) && valor < peligro - 0.0001 && hasta > peligro ? peligro : hasta; }
    // Texto del valor; por defecto porcentaje del recorrido.
    property string textoValor: Math.round(fraccion * 100) + "%"
    property real radio: Tema.radioForma + 4
    property real inclinacion: Tema.inclinacion     // 0: recto (AjusteRecto)
    property real parteBarra: 0.7       // cuanto del ancho es barra; el resto, nombre y valor
    property bool rueda: true           // false: la rueda pasa de largo (p. ej. para desplazar la lista)
    signal movido(real valor)

    readonly property real fraccion: Math.max(0, Math.min(1, (valor - minimo) / (maximo - minimo)))
    // Lo que se dibuja sigue al valor con animacion (al arrastrar, con teclas, rueda o ↺).
    readonly property real fraccionVista: Math.max(0, Math.min(1, sigue.valor))
    Resorte { id: sigue; meta: ajuste.fraccion; tipo: "seco"; respuesta: area.pressed ? 0.12 : 0.24 }
    // Rastro: al bajar, el relleno anterior se queda un instante y luego alcanza.
    readonly property real fraccionRastro: Math.max(0, rastro.valor)
    Resorte { id: rastro; meta: ajuste.fraccion; tipo: "largo" }
    readonly property bool tienePredeterminado: !isNaN(predeterminado)
    readonly property real fraccionPred: tienePredeterminado
        ? Math.max(0, Math.min(1, (predeterminado - minimo) / (maximo - minimo))) : 0
    readonly property bool enPredeterminado: tienePredeterminado && Math.abs(valor - predeterminado) < paso / 2
    readonly property bool seleccionado: activeFocus
    readonly property bool encima: area.containsMouse || area.pressed
    readonly property bool esDeslizador: true      // para soltar la seleccion como Deslizador
    readonly property int hueco: 6

    Layout.fillWidth: true
    implicitWidth: 420
    implicitHeight: 64
    activeFocusOnTab: true

    function poner(v) {
        const pasos = Math.round((v - minimo) / paso);
        movido(Math.max(minimo, Math.min(maximo, minimo + pasos * paso)));
    }
    function soltar() {
        for (let p = parent; p; p = p.parent) {
            if (p.raizFoco === true) { p.forceActiveFocus(); return; }
        }
        focus = false;
    }
    Keys.onPressed: e => {
        const p = (e.modifiers & Qt.ShiftModifier) ? paso / 5 : paso;
        if (e.key === Qt.Key_H || e.key === Qt.Key_Left || e.key === Qt.Key_Down) { poner(valor - p); e.accepted = true; }
        else if (e.key === Qt.Key_L || e.key === Qt.Key_Right || e.key === Qt.Key_Up) { poner(frenar(valor + p)); e.accepted = true; }
        else if (e.key === Qt.Key_Escape) { soltar(); e.accepted = true; }
    }

    // Tarjeta de la fila
    Forma {
        inclinacion: ajuste.inclinacion
        anchors.fill: parent
        radius: ajuste.radio
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: ajuste.seleccionado ? Qt.tint(Tema.superficie, Tema.alfa(ajuste.tonoActual, 0.18))
                                           : (ajuste.encima ? Tema.superficie2 : Tema.superficie)
                Behavior on color { Tinte {} }
            }
            GradientStop {
                position: 1
                color: ajuste.encima ? Tema.superficie2 : Tema.superficie
                Behavior on color { Tinte {} }
            }
        }
        border.width: ajuste.seleccionado ? Tema.fichaBorde : 0
        border.color: ajuste.tonoActual
    }

    // Etiqueta y valor
    Column {
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.right: barra.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Texto { width: parent.width; text: ajuste.etiqueta; tipo: "control"; tono: Tema.texto }
        Contador { texto: ajuste.textoValor; tipo: "opcion"; peso: Font.Medium }
    }

    // Barra
    Item {
        id: barra
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: ajuste.hueco
        width: parent.width * ajuste.parteBarra

        readonly property real radio: Tema.radioDentro(ajuste.radio, ajuste.hueco)
        readonly property real anchoAgarradera: 14
        readonly property real recorrido: width - anchoAgarradera
        readonly property real xAgarradera: recorrido * ajuste.fraccionVista

        Forma {
            inclinacion: ajuste.inclinacion
            anchors.fill: parent
            radius: barra.radio
            color: Tema.fondoAlto
        }
        // Tramo de peligro: desde el centro de la agarradera cuando esta justo en `peligro`.
        Forma {
            inclinacion: ajuste.inclinacion
            visible: !isNaN(ajuste.peligro)
            x: visible ? barra.recorrido * (ajuste.peligro - ajuste.minimo) / (ajuste.maximo - ajuste.minimo) + barra.anchoAgarradera / 2 : 0
            width: parent.width - x
            height: parent.height
            radius: barra.radio
            topLeftRadius: 0
            bottomLeftRadius: 0
            color: Tema.alfa(ajuste.tonoPeligro, 0.28)
        }
        // Rastro (debajo del relleno): solo se ve al bajar.
        Forma {
            inclinacion: ajuste.inclinacion
            width: barra.recorrido * ajuste.fraccionRastro + barra.anchoAgarradera
            height: parent.height
            radius: barra.radio
            color: Tema.alfa(ajuste.tonoActual, 0.4)
        }
        // Relleno hasta la agarradera
        Forma {
            inclinacion: ajuste.inclinacion
            width: barra.xAgarradera + barra.anchoAgarradera
            height: parent.height
            radius: barra.radio
            color: ajuste.encima || ajuste.seleccionado ? Qt.lighter(ajuste.tonoActual, 1.08) : ajuste.tonoActual
            Behavior on color { Tinte {} }
        }
        // Agarradera: bloque mas claro al final del relleno
        Forma {
            inclinacion: ajuste.inclinacion
            x: barra.xAgarradera
            width: barra.anchoAgarradera
            height: parent.height
            radius: barra.radio
            color: Qt.lighter(ajuste.tonoActual, area.pressed ? 1.6 : ajuste.encima ? 1.45 : 1.35)
            Behavior on color { Tinte {} }
        }
        // Marca del predeterminado: linea alta dentro de la agarradera o puntito en la barra.
        Forma {
            inclinacion: ajuste.inclinacion
            visible: ajuste.tienePredeterminado
            readonly property real centroX: ajuste.enPredeterminado
                ? barra.xAgarradera + barra.anchoAgarradera / 2
                : barra.recorrido * ajuste.fraccionPred + barra.anchoAgarradera / 2
            x: centroX - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 7 + (parent.height - 25) * alza.valor
            Resorte { id: alza; meta: ajuste.enPredeterminado ? 1 : 0; tipo: "vivo" }
            radius: 1.5
            color: ajuste.enPredeterminado ? Qt.rgba(1, 1, 1, 0.9) : Tema.alfa(Tema.texto, 0.45)
            Behavior on color { Tinte {} }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Doble clic: regresa al predeterminado.
        onDoubleClicked: if (ajuste.tienePredeterminado) { repuesto = true; ajuste.movido(ajuste.predeterminado); }
        // Tras el doble clic el boton sigue apretado: un temblor del raton no debe mover el valor.
        property bool repuesto: false
        function aValor(mx) {
            const x = mx - barra.x - barra.anchoAgarradera / 2;
            return ajuste.minimo + Math.max(0, Math.min(1, x / barra.recorrido)) * (ajuste.maximo - ajuste.minimo);
        }
        onPressed: m => {
            repuesto = false;
            ajuste.forceActiveFocus();
            if (m.x >= barra.x) ajuste.poner(aValor(m.x));
        }
        onPositionChanged: m => { if (pressed && !repuesto && m.x >= barra.x - 20) ajuste.poner(aValor(m.x)); }
        onWheel: r => {
            // Solo sobre la barra: en lo demas, y mientras la lista se desplaza, la rueda es de la lista.
            if (!ajuste.rueda || r.x < barra.x || Date.now() - Paneles.rodado < 400) { r.accepted = false; return; }
            ajuste.poner(ajuste.frenar(ajuste.valor + (r.angleDelta.y > 0 ? ajuste.paso : -ajuste.paso)));
        }
        onContainsMouseChanged: {
            const otro = ajuste.Window.activeFocusItem;
            if (containsMouse && otro && otro !== ajuste && otro.esDeslizador === true) otro.soltar();
        }
    }

    // Restablecer: se asoma por detras de la fila cuando no esta en el predeterminado.
    Asomo {
        inclinacion: ajuste.inclinacion
        mostrar: ajuste.tienePredeterminado && !ajuste.enPredeterminado
        radio: ajuste.radio
        onPulsado: ajuste.movido(ajuste.predeterminado)
    }
    Connections { target: ajuste; function onMovido(v) { Sonidos.mueve((v - ajuste.minimo) / (ajuste.maximo - ajuste.minimo)); } }
}
