import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Fila de ajuste con barra (FormSliderBar de osu!): etiqueta y valor en la mitad izquierda y la barra en la derecha.
// - La linea clara marca el valor predeterminado: alta si es el actual; si no, un puntito.
// - El boton ↺ asoma a la derecha cuando el valor no es el predeterminado; doble clic tambien regresa.
// - Un clic la selecciona (orilla brillante) y se controla con h/l o flechas (Shift: paso fino).
Item {
    id: ajuste

    property string etiqueta: ""
    property string palabras: ""            // otras palabras con las que la encuentra el buscador
    property real valor: 0
    property real minimo: 0
    property real maximo: 1
    property real predeterminado: NaN       // NaN: sin predeterminado (ni marca ni ↺)
    property real paso: (maximo - minimo) / 20
    property color tono: Tema.panel.acento
    // Zona de peligro: arriba de este valor (NaN: sin zona) la barra va
    // tenida y el color pasa a `tonoPeligro`. La rueda y las teclas hacen una parada ahi.
    property real peligro: NaN
    property color tonoPeligro: Tema.naranja
    readonly property bool enPeligro: !isNaN(peligro) && valor > peligro + (maximo - minimo) * 0.001
    property color tonoActual: enPeligro ? tonoPeligro : tono
    function frenar(hasta) { return !isNaN(peligro) && valor < peligro - 0.0001 && hasta > peligro ? peligro : hasta; }
    // Texto del valor; por defecto porcentaje del recorrido.
    property string textoValor: Math.round(fraccion * 100) + "%"
    property bool rueda: true           // false: la rueda pasa de largo (p. ej. para desplazar la lista)
    signal movido(real valor)

    readonly property real fraccion: Math.max(0, Math.min(1, (valor - minimo) / (maximo - minimo)))
    // Lo que se dibuja sigue al valor (250 ms OutElasticQuarter).
    property real fraccionVista: fraccion
    Behavior on fraccionVista { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutElastic; easing.period: 1.2 } }
    readonly property bool tienePredeterminado: !isNaN(predeterminado)
    readonly property real fraccionPred: tienePredeterminado
        ? Math.max(0, Math.min(1, (predeterminado - minimo) / (maximo - minimo))) : 0
    readonly property bool enPredeterminado: tienePredeterminado && Math.abs(valor - predeterminado) < paso / 2
    readonly property bool esDeslizador: true      // para soltar la seleccion
    readonly property real inclinacion: 0          // para Enfoque

    Layout.fillWidth: true
    implicitWidth: 360
    implicitHeight: Math.max(50, letras.implicitHeight + 17)
    activeFocusOnTab: true
    component Cambio: ColorAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutQuint }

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

    FondoRenglon { id: fondo; anchors.fill: parent; encima: area.containsMouse || area.pressed; enfocado: ajuste.activeFocus }
    Column {
        id: letras
        x: 9
        width: barra.x - 19
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Rotulo { width: parent.width; texto: ajuste.etiqueta }
        Letra { width: parent.width; text: ajuste.textoValor; osu: 16; peso: Font.Medium; elide: Text.ElideRight }
    }

    Item {
        id: barra
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: (parent.width - 14) / 2
        height: 40
        readonly property bool encima: area.pressed || area.containsMouse && area.mouseX >= x
        readonly property real agarradera: 10
        readonly property real recorrido: width - agarradera
        readonly property real x0: recorrido * ajuste.fraccionVista

        Rectangle { anchors.fill: parent; radius: 5; color: Tema.panel.fondo }
        // Tramo de peligro.
        Rectangle {
            visible: !isNaN(ajuste.peligro)
            x: visible ? barra.recorrido * (ajuste.peligro - ajuste.minimo) / (ajuste.maximo - ajuste.minimo) + 5 : 0
            width: parent.width - x
            height: parent.height
            topRightRadius: 5
            bottomRightRadius: 5
            color: Tema.alfa(ajuste.tonoPeligro, 0.22)
        }
        Rectangle {
            width: barra.x0 + 5
            height: parent.height
            topLeftRadius: 5
            bottomLeftRadius: 5
            color: Qt.colorEqual(ajuste.tonoActual, Tema.panel.acento) ? Tema.panel.orilla : Qt.darker(ajuste.tonoActual, 1.5)
            Behavior on color { Cambio {} }
        }
        Rectangle {
            x: barra.x0
            width: barra.agarradera
            height: parent.height
            radius: 5
            color: barra.encima || ajuste.activeFocus ? ajuste.tonoActual : Tema.oscuro(ajuste.tonoActual, 0.1)
            Behavior on color { Cambio {} }
        }
        Rectangle {
            visible: ajuste.tienePredeterminado
            x: barra.recorrido * ajuste.fraccionPred + 3
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: ajuste.enPredeterminado ? 28 : 6
            Behavior on height { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutElastic; easing.period: 1.2 } }
            radius: 2
            color: barra.encima || ajuste.activeFocus ? "#ffffff" : Tema.panel.contenido
            opacity: 0.45
            Behavior on color { Cambio {} }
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
            const x = mx - barra.x - barra.agarradera / 2;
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

    Asomo { mostrar: ajuste.tienePredeterminado && !ajuste.enPredeterminado; onPulsado: ajuste.movido(ajuste.predeterminado) }
    Connections { target: ajuste; function onMovido(v) { Sonidos.mueve((v - ajuste.minimo) / (ajuste.maximo - ajuste.minimo)); } }
}
