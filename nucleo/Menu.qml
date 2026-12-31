import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.nucleo

// Menu contextual con el aspecto de la lista del Selector: caja inclinada que crece hacia abajo desde
// `ancla`, renglones que entran desde la derecha y flechita en el marcado. Muestra un menu del sistema
// (QsMenuHandle), como los de la bandeja:
//   Menu { screen: ...; menu: icono.menu; ancla: x; arriba: y; saliendo: ...; onCerrar: ... }
// Un submenu se abre en el mismo lugar, con un renglon arriba para volver. Teclado: flechas, Enter y Esc.
// Ocupa toda la pantalla (transparente) para que un clic en cualquier otro lado lo cierre.
PanelWindow {
    id: ventana

    property var menu: null
    property real ancla: 0              // centro del menu, en x
    property real arriba: 0
    property color tono: Tema.azul
    property bool saliendo: false
    signal cerrar

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "escritorio-menu"
    WlrLayershell.keyboardFocus: saliendo ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: saliendo ? sinRaton : null
    Region { id: sinRaton }

    readonly property real k: Tema.inclinacion
    readonly property int orilla: 4
    readonly property int altoFila: 30

    // El menu y los submenus abiertos. Todos siguen vivos: al soltar uno, sus submenus se borran.
    property var pila: menu ? [menu] : []
    readonly property var nivel: niveles.count > 0 ? niveles.itemAt(pila.length - 1) : null
    function entrar(e) { pila = [...pila, e]; Sonidos.toca("menu-sub-open"); }
    function volver() { if (pila.length > 1) pila = pila.slice(0, -1); else cerrar(); }

    // Misma curva y tiempos que el Selector.
    property real crece: 0
    NumberAnimation { id: abrirse; target: ventana; property: "crece"; to: 1; duration: Movimiento.ms(500); easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0.75, 0.2, 1, 1, 1] }
    NumberAnimation { id: recogerse; target: ventana; property: "crece"; to: 0; duration: Movimiento.ms(180); easing.type: Easing.OutCubic }
    onSaliendoChanged: if (saliendo) { abrirse.stop(); recogerse.start(); Sonidos.toca("menu-close"); } else { recogerse.stop(); abrirse.start(); }
    Component.onCompleted: { abrirse.start(); Sonidos.toca("menu-open"); }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: ventana.cerrar() }

    Item {
        id: caja
        readonly property real altoMaximo: ventana.height - ventana.arriba - 24
        Resorte { id: ancho; meta: ventana.nivel?.ancho ?? 200; tipo: "agil" }
        Resorte { id: alto; meta: Math.min(caja.altoMaximo, (ventana.nivel?.alto ?? ventana.altoFila) + 2 * ventana.orilla); tipo: "agil" }
        // Sin salirse: la orilla de arriba por la derecha y la de abajo por la izquierda.
        x: Math.max(12 + ventana.k * alto.meta, Math.min(ventana.width - 12 - ancho.valor, ventana.ancla - ancho.valor / 2))
        y: ventana.arriba
        width: ancho.valor
        height: alto.valor * ventana.crece
        opacity: ventana.saliendo ? Math.min(1, ventana.crece * 1.5) : Math.min(1, ventana.crece * 12)
        focus: true
        Keys.onPressed: e => {
            const n = ventana.nivel;
            e.accepted = true;
            if (e.key === Qt.Key_Down) n?.mover(1);
            else if (e.key === Qt.Key_Up) n?.mover(-1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space || e.key === Qt.Key_Right) n?.pulsar(e.key === Qt.Key_Right);
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backspace) { if (ventana.pila.length > 1) ventana.volver(); }
            else if (e.key === Qt.Key_Escape) ventana.volver();
            else e.accepted = false;
        }

        // La Forma se inclina sobre su centro: se corre medio alto para que la orilla de arriba no se mueva.
        Forma {
            x: -ventana.k * height / 2
            width: parent.width
            height: parent.height
            radius: Tema.radioForma + 2
            color: Tema.fondoAlto
            border.width: 1
            border.color: Tema.superficie2
            sombra: true
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }     // un clic en la caja no cierra
        }

        // Mas ancho que la caja: solo recorta arriba y abajo, no los lados inclinados.
        Item {
            id: recorte
            readonly property real holgura: ventana.k * alto.valor + 16
            x: -holgura
            y: ventana.orilla
            width: parent.width + 2 * holgura
            height: Math.max(0, parent.height - 2 * ventana.orilla)
            clip: true

            Repeater {
                id: niveles
                model: ScriptModel { values: ventana.pila }
                Item {
                    id: nivel
                    required property var modelData
                    required property int index
                    readonly property bool esSub: index > 0
                    readonly property bool actual: index === ventana.pila.length - 1
                    anchors.fill: parent
                    visible: actual
                    property bool regreso: false        // se vuelve a el: entra desde la izquierda
                    onActualChanged: if (actual) { regreso = true; marcada = -1; for (let i = 0; i < filas.count; i++) filas.itemAt(i)?.llegar(); }

                    QsMenuOpener { id: abridor; menu: nivel.modelData }
                    // El renglon de volver va primero.
                    readonly property var entradas: [...(esSub ? [null] : []), ...abridor.children.values]
                    readonly property real alto: columna.implicitHeight
                    readonly property real ancho: {
                        let m = 190;
                        for (let i = 0; i < filas.count; i++) m = Math.max(m, filas.itemAt(i)?.pide ?? 0);
                        return Math.min(360, m) + 2 * ventana.orilla;
                    }

                    property int marcada: -1
                    function sirve(i) { const f = filas.itemAt(i); return f && !f.raya && f.sirve; }
                    function mover(d) {
                        const n = filas.count;
                        let i = marcada < 0 && d < 0 ? 0 : marcada;
                        for (let v = 0; v < n; v++) {
                            i = (i + d + n) % n;
                            if (sirve(i)) { marcada = i; break; }
                        }
                        const f = filas.itemAt(marcada);
                        if (!f) return;
                        if (f.y < rec.meta) rec.meta = rec.sujetar(f.y);
                        else if (f.y + f.height > rec.meta + recorte.height) rec.meta = rec.sujetar(f.y + f.height - recorte.height);
                    }
                    function pulsar(soloEntrar) {
                        const f = filas.itemAt(marcada);
                        if (f && (!soloEntrar || f.modelData?.hasChildren)) f.elegir();
                    }

                    Recorrido { id: rec; maximo: Math.max(0, nivel.alto + 2 * ventana.orilla - alto.meta) }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; enabled: rec.maximo > 0; onWheel: r => rec.rueda(r) }

                    Texto {
                        // Algunas apps tardan en mandar su menu.
                        visible: filas.count === 0
                        x: recorte.holgura + 14
                        height: ventana.altoFila
                        verticalAlignment: Text.AlignVCenter
                        text: "Sin opciones"
                        tipo: "control"
                        tono: Tema.textoTenue
                    }
                    Column {
                        id: columna
                        x: recorte.holgura + ventana.orilla
                        y: -rec.valor
                        width: caja.width - 2 * ventana.orilla
                        Repeater {
                            id: filas
                            model: ScriptModel { values: nivel.entradas }
                            Item {
                                id: fila
                                required property var modelData     // QsMenuEntry, o null: volver
                                required property int index
                                readonly property bool vuelve: modelData === null
                                readonly property bool raya: modelData?.isSeparator ?? false
                                readonly property bool sirve: vuelve || (modelData?.enabled ?? false)
                                readonly property bool elegible: (modelData?.buttonType ?? QsMenuButtonType.None) !== QsMenuButtonType.None
                                readonly property bool puesta: elegible && modelData.checkState !== Qt.Unchecked
                                readonly property string dibujo: modelData?.icon ?? ""
                                readonly property bool senalada: index === nivel.marcada
                                readonly property real pide: raya ? 0 : letras.implicitWidth + (dibujo !== "" ? 26 : 0) + 58
                                function elegir() {
                                    if (!sirve || ventana.saliendo) return;
                                    if (vuelve) ventana.volver();
                                    else if (modelData.hasChildren) ventana.entrar(modelData);
                                    else { Sonidos.toca("menu-open-select"); modelData.triggered(); ventana.cerrar(); }
                                }
                                function llegar() { llegada.entrar(index); }

                                width: columna.width
                                height: raya ? 9 : ventana.altoFila
                                opacity: llegada.opacidad
                                transform: Translate { x: -ventana.k * (ventana.orilla + fila.y - rec.valor + fila.height / 2) }
                                Llegada { id: llegada; distancia: nivel.regreso ? -48 : 48; escalon: 16; respuesta: 0.28 }
                                Component.onCompleted: llegar()

                                // Se prende de golpe y se apaga despacio: al recorrer el menu deja estela.
                                property real luz: 0
                                Resorte { id: empuja; meta: fila.senalada ? 1 : 0; respuesta: 0.24; freno: fila.senalada ? 0.55 : 1 }
                                onSenaladaChanged: { if (senalada) Sonidos.pasar(); prender.stop(); apagar.stop(); senalada ? prender.start() : apagar.start(); }
                                NumberAnimation { id: prender; target: fila; property: "luz"; to: 1; duration: Movimiento.ms(60) }
                                NumberAnimation { id: apagar; target: fila; property: "luz"; to: 0; duration: Movimiento.ms(500); easing.type: Easing.OutCubic }

                                Rectangle {
                                    visible: fila.raya
                                    anchors.centerIn: parent
                                    width: parent.width - 24
                                    height: 1
                                    color: Tema.superficie2
                                }
                                Forma {
                                    visible: !fila.raya
                                    anchors.fill: parent
                                    radius: Tema.radioDentro(Tema.radioForma + 2, ventana.orilla)
                                    color: Tema.alfa(ventana.tono, 0.42)
                                    opacity: fila.luz
                                }
                                Item {
                                    visible: !fila.raya
                                    anchors.fill: parent
                                    opacity: fila.sirve ? 1 : 0.4
                                    transform: Translate { x: llegada.corrida }
                                    Icono {
                                        x: 2 + 6 * empuja.valor
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !fila.vuelve
                                        opacity: Math.max(0, Math.min(1, empuja.valor))
                                        text: "󰅂"
                                        tam: "chico"
                                        tono: Tema.texto
                                    }
                                    Icono {
                                        visible: fila.vuelve
                                        x: 8 - 4 * empuja.valor
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "󰅁"
                                        tam: "chico"
                                        tono: ventana.tono
                                    }
                                    IconImage {
                                        id: imagen
                                        visible: fila.dibujo !== ""
                                        x: 14 + 12 * empuja.valor
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitSize: 18
                                        source: fila.dibujo
                                    }
                                    Texto {
                                        id: letras
                                        x: (fila.vuelve ? 28 : 14 + 12 * empuja.valor) + (imagen.visible ? 26 : 0)
                                        width: Math.min(implicitWidth, parent.width - x - 32)
                                        anchors.verticalCenter: parent.verticalCenter
                                        textFormat: Text.PlainText
                                        text: fila.vuelve ? (nivel.modelData?.text || "Volver") : (fila.modelData?.text ?? "")
                                        tipo: "control"
                                        font.weight: fila.vuelve ? Font.Black : Tema.tipos.control.peso
                                        tono: fila.vuelve ? ventana.tono : Tema.texto
                                    }
                                    Icono {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: text !== ""
                                        text: fila.modelData?.hasChildren ? "󰅂"
                                            : !fila.elegible ? ""
                                            : fila.modelData.buttonType === QsMenuButtonType.RadioButton ? (fila.puesta ? "󰐾" : "󰄰")
                                            : fila.puesta ? "󰄵" : "󰄱"
                                        tam: "chico"
                                        tono: fila.puesta ? ventana.tono : Tema.textoTenue
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !fila.raya
                                    hoverEnabled: true
                                    cursorShape: fila.sirve ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onEntered: nivel.marcada = fila.sirve ? fila.index : -1
                                    onExited: if (nivel.marcada === fila.index) nivel.marcada = -1
                                    onClicked: fila.elegir()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
