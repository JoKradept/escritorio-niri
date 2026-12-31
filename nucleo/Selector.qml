import QtQuick
import QtQuick.Controls
import qs.nucleo

// Lista desplegable en forma de pildora: [ Titulo | Valor  v ]
// El titulo es opcional. opciones: [{ valor: ..., texto: "..." }]
// Abierta: flechas y Enter eligen, y escribir filtra la lista (lo escrito sale en la pildora).
Item {
    id: selector

    property string titulo: ""
    property var opciones: []
    property var valor
    property bool habilitado: true
    property int anchoValor: 150
    property real anchoTotal: 0          // > 0: ancho de toda la pildora, titulo incluido
    property real anchoLista: 0          // > 0: la lista puede ser mas ancha que la pildora
    // Con `etiqueta` es una tarjeta como la fila de Ajuste: etiqueta arriba, valor abajo, y la lista
    // en su propia caja con contorno. El que la acomoda deja `Layout.bottomMargin: empuje` para que
    // la lista abierta empuje lo de abajo en vez de taparlo, como en la configuracion de osu!.
    property string etiqueta: ""
    property string palabras: ""         // otras palabras con las que lo encuentra el buscador de los ajustes
    property var predeterminado: undefined      // en tarjeta: asoma el ↺ cuando es otro
    readonly property bool tarjeta: etiqueta !== ""
    property color tono: tarjeta ? Tema.morado : Tema.azul
    readonly property real empuje: tarjeta ? lista.crece * (lista.altoFinal + lista.separa) : 0
    property real radio: tarjeta ? Tema.radioForma + 4 : Tema.radioForma
    property bool sombra: false
    // Relieve estilo osu!: degradado afuera y la pildora un hueco mas chica adentro.
    property bool relieve: false
    readonly property real huecoRelieve: relieve ? Tema.huecoRelieve : 0
    readonly property real radioDentro: relieve ? Tema.radioDentro(radio, huecoRelieve) : radio
    // Lista sin fondo: cada opcion flota con su propio fondo.
    property bool listaSinFondo: false
    // Lista recta: la pildora sigue inclinada, pero las opciones bajan alineadas en vez de seguir
    // la diagonal. Para listas largas o cerca de la orilla izquierda de la pantalla.
    property bool listaRecta: false
    property bool conEntrada: true       // false: las opciones aparecen quietas
    // Como se marca la opcion elegida: "suave" (gris, como osu!) o "llena" (azul con palomita).
    // Se combina con cualquier lista.
    property string seleccion: listaSinFondo ? "llena" : "suave"
    readonly property alias capaLista: lista       // para pruebas
    readonly property alias vistaLista: vista      // para pruebas
    // Dentro de algo agrandado con `scale`: la lista vive aparte y hay que decirle cuanto.
    property real escala: 1
    signal elegido(var valor)

    readonly property string textoActual: {
        for (const o of opciones)
            if (o.valor === valor) return o.texto;
        return "—";
    }
    readonly property bool abierto: lista.opened
    function abrir() { lista.open(); }

    // ---- buscar y moverse con el teclado
    property string busca: ""
    property int marcada: -1                // renglon senalado, por raton o teclas
    property bool porTeclas: false          // el raton quieto no le gana a las teclas
    readonly property bool buscable: opciones.length > 6    // con pocas, el cursor de texto estorba
    function plano(t) { return ("" + t).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    readonly property var vistas: busca === "" ? opciones : opciones.filter(o => plano(o.texto).includes(plano(busca)))
    onBuscaChanged: marcada = busca !== "" && vistas.length > 0 ? 0 : -1
    function moverMarca(n) {
        if (vistas.length === 0) return;
        porTeclas = true;
        const desde = marcada >= 0 ? marcada : vistas.findIndex(o => o.valor === valor);
        marcada = desde < 0 ? (n > 0 ? 0 : vistas.length - 1) : Math.max(0, Math.min(vistas.length - 1, desde + n));
        vista.positionViewAtIndex(marcada, ListView.Contain);
    }
    function escoger(o) {
        lista.close();
        if (o && o.valor !== valor) elegido(o.valor);
    }

    implicitWidth: anchoTotal > 0 ? anchoTotal : tramoTitulo.width + anchoValor
    implicitHeight: tarjeta ? 64 : 32
    opacity: habilitado ? 1 : 0.4

    Asomo {
        mostrar: selector.tarjeta && selector.habilitado && selector.predeterminado !== undefined && selector.predeterminado !== selector.valor
        radio: selector.radio
        onPulsado: selector.elegido(selector.predeterminado)
    }

    // Capa de afuera del relieve.
    Relieve {
        visible: selector.relieve
        anchors.fill: parent
        radius: selector.radio
        sombra: selector.sombra
        encima: area.containsMouse || selector.abierto
    }

    // Fondo de toda la pildora (tramo del valor).
    Forma {
        id: fondo
        anchors.fill: parent
        anchors.margins: selector.huecoRelieve
        radius: selector.radioDentro
        sombra: selector.sombra && !selector.relieve
        color: selector.titulo !== "" ? (area.containsMouse || selector.abierto ? Tema.fondoMedio : Tema.fondo)
             : area.containsMouse || selector.abierto ? Tema.superficie2 : Tema.superficie
        border.width: selector.tarjeta ? (selector.abierto || area.containsMouse ? Tema.fichaBorde : 0) : selector.abierto ? 1 : 0
        border.color: selector.tarjeta ? Tema.alfa(Qt.lighter(selector.tono, 1.2), selector.abierto ? 1 : 0.6) : Tema.alfa(Tema.acento, 0.6)
        Behavior on color { Tinte {} }
    }

    // Tramo claro del titulo, pegado a la izquierda (ShearedDropdown de osu!).
    Item {
        id: tramoTitulo
        visible: selector.titulo !== ""
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: visible ? textoTitulo.implicitWidth + 32 : 0

        Forma {
            anchors.fill: parent
            anchors.leftMargin: selector.huecoRelieve
            anchors.topMargin: selector.huecoRelieve
            anchors.bottomMargin: selector.huecoRelieve
            radius: selector.radioDentro   // al ras del fondo: mismo radio
            color: area.containsMouse || selector.abierto ? Tema.superficie2 : Tema.superficie
            Behavior on color { Tinte {} }
        }
        Texto {
            id: textoTitulo
            anchors.centerIn: parent
            text: selector.titulo
            tipo: "boton"
            font.weight: Font.Bold
        }
    }

    Texto {
        anchors.left: tramoTitulo.right
        anchors.right: flecha.left
        anchors.leftMargin: 14
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: selector.tarjeta ? 10 : 0
        visible: !cursorTexto.visible
        text: selector.textoActual
        tipo: selector.tarjeta ? "opcion" : "control"
        font.weight: selector.tarjeta ? Font.Medium : Tema.tipos.control.peso
    }
    Texto {
        visible: selector.tarjeta
        x: 16
        width: flecha.x - 24
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -11
        text: selector.etiqueta
        tipo: "control"
    }
    Row {
        id: cursorTexto
        anchors.verticalCenterOffset: selector.tarjeta ? 10 : 0
        visible: selector.abierto && (selector.buscable || selector.busca !== "")
        anchors.left: tramoTitulo.right
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Texto {
            width: Math.min(implicitWidth, flecha.x - tramoTitulo.width - 28)
            elide: Text.ElideLeft
            text: selector.busca
            tipo: "control"
        }
        Rectangle {
            width: 1.5
            height: 16
            anchors.verticalCenter: parent.verticalCenter
            color: Tema.texto
            Timer { running: cursorTexto.visible; interval: 530; repeat: true; onTriggered: parent.opacity = 1 - parent.opacity }
        }
    }
    Icono {
        id: flecha
        anchors.right: parent.right
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        text: "󰅀"
        tono: Tema.texto
        font.weight: Font.Bold
        rotation: gira.valor
        Resorte { id: gira; meta: selector.abierto ? 180 : 0; tipo: "vivo" }
        // Baja un poquito con el raton: avisa hacia donde se abre.
        anchors.verticalCenterOffset: baja.valor
        Resorte { id: baja; meta: area.pressed ? 4 : area.containsMouse && !selector.abierto ? 2 : 0; tipo: "vivo" }
    }

    Suena { target: area; clic: false }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: selector.habilitado
        cursorShape: Qt.PointingHandCursor
        onClicked: lista.opened ? lista.close() : lista.open()
    }

    // Lista: sale debajo de toda la pildora, titulo incluido (como en osu!). Sigue la diagonal; si no caben todas las
    // opciones se desplaza, con riel y pulgar inclinados (igual que Seccion).
    Popup {
        id: lista
        onOpened: Sonidos.toca("dropdown-open")
        onClosed: Sonidos.toca("dropdown-close")
        scale: selector.escala
        transformOrigin: Popup.TopLeft
        // La lista continua la diagonal de la pildora: se corre a la izquierda lo que la
        // inclinacion empuja su borde de arriba (centro de la lista vs. centro de la pildora).
        // Borde de arriba de la lista = borde de abajo de la pildora.
        // Su borde derecho sigue la diagonal del borde derecho de la pildora; es justo del ancho de
        // toda la pildora (titulo y valor): su orilla de arriba coincide con la de abajo de la pildora.
        // Recta: cae justo debajo del borde de abajo de la pildora.
        x: selector.width - width - (selector.listaRecta ? Tema.inclinacion * selector.height / 2 : k * (height / 2 + selector.height / 2 + 2))
        // Un clic en la pildora no cuenta como "afuera": lo maneja su MouseArea (abre/cierra).
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        readonly property real separa: selector.tarjeta ? 8 : 2
        y: selector.height + separa
        width: Math.max(selector.width, selector.anchoLista)
        // Al abrir crece hacia abajo (`crece` 0 -> 1) mientras aparece, como en osu!; al cerrar se
        // recoge. El contenido ya tiene su alto final: solo se va destapando.
        readonly property real altoFinal: ajusta.valor
        Resorte { id: ajusta; tipo: "agil"; animar: selector.abierto; meta: Math.min(Math.max(30, vista.contentHeight) + lista.topPadding + lista.bottomPadding, 268) }
        property real crece: 0
        // Arranca de golpe (la mitad en 25 ms) y se asienta despacio.
        readonly property var curvaAbrir: [0, 0.75, 0.2, 1, 1, 1]
        height: altoFinal * crece
        NumberAnimation { id: abrirse; target: lista; property: "crece"; to: 1; duration: Movimiento.ms(500); easing.type: Easing.BezierSpline; easing.bezierCurve: lista.curvaAbrir }
        NumberAnimation { id: recogerse; target: lista; property: "crece"; to: 0; duration: Movimiento.ms(180); easing.type: Easing.OutCubic }
        onAboutToShow: { selector.busca = ""; selector.marcada = -1; selector.porTeclas = false; recogerse.stop(); abrirse.start(); }
        onAboutToHide: { abrirse.stop(); recogerse.start(); }
        // Como osu!: renglones casi al ras de la orilla. La lista sin fondo conserva su hueco.
        readonly property real orilla: selector.listaSinFondo || selector.tarjeta ? Tema.hueco : 2
        padding: orilla

        readonly property real k: selector.listaRecta ? 0 : Tema.inclinacion
        // Recorrido horizontal a la altura `y` de la lista (medida desde arriba del popup).
        function recorrido(y) { return -k * (y - height / 2); }
        readonly property bool desborda: vista.contentHeight + topPadding + bottomPadding > 269

        // La caja se vuelve opaca casi de inmediato, cuando apenas empieza a crecer: si no, sus
        // letras se revuelven con lo que hay detras.
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Movimiento.ms(40) }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Movimiento.ms(160) }
        }

        background: Forma {
            inclinacion: lista.k
            visible: !selector.listaSinFondo
            color: Tema.fondo   // opaco (no se ve lo de atras)
            border.width: selector.tarjeta ? Tema.fichaBorde : 0
            border.color: Qt.lighter(selector.tono, 1.2)
        }

        contentItem: Item {
            id: contenidoLista
            focus: true
            Keys.onPressed: e => {
                e.accepted = true;
                if (e.key === Qt.Key_Down) selector.moverMarca(1);
                else if (e.key === Qt.Key_Up) selector.moverMarca(-1);
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) selector.escoger(selector.vistas[selector.marcada]);
                else if (e.key === Qt.Key_Backspace) selector.busca = selector.busca.slice(0, -1);
                else if (e.key === Qt.Key_Escape && selector.busca !== "") selector.busca = "";
                else if (e.text.length > 0 && e.text >= " " && e.key !== Qt.Key_Delete && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier))) selector.busca += e.text;
                else e.accepted = false;
            }
            Texto {
                visible: selector.vistas.length === 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                text: "Nada coincide"
                tipo: "control"
                tono: Tema.textoTenue
            }

            // Mas ancha que el popup: solo recorta arriba y abajo, no los lados inclinados.
            Item {
              id: recorte
              readonly property real holgura: lista.k * lista.altoFinal / 2 + 16
              x: -holgura
              width: contenidoLista.width + 2 * holgura
              height: contenidoLista.height
              clip: true

            ListView {
                id: vista
                readonly property real holgura: recorte.holgura
                width: recorte.width
                height: Math.max(0, lista.altoFinal - lista.topPadding - lista.bottomPadding)
                clip: true
                model: selector.vistas
                boundsBehavior: Flickable.StopAtBounds
                spacing: selector.listaSinFondo ? Tema.hueco : 0

                // ListView acomoda el delegado en x = 0: el contenido va en `dentro`,
                // recorrido por la holgura y por la diagonal.
                delegate: Item {
                    id: fila
                    required property var modelData
                    required property int index
                    // Al abrir, las opciones entran desde la derecha, una tras otra.
                    readonly property real corrida: llegada.corrida
                    opacity: llegada.opacidad
                    Llegada { id: llegada; distancia: 48; escalon: 16; respuesta: 0.28 }
                    // Con fondo de lista solo se deslizan las letras: el renglon completo se saldria por
                    // la orilla. Sin fondo, cada opcion flota y se mueve entera.
                    readonly property real corridaLetras: selector.listaSinFondo ? 0 : corrida
                    Connections {
                        target: lista
                        function onAboutToShow() {
                            if (!selector.conEntrada) return;
                            const lugar = Math.round((fila.y - vista.contentY) / (fila.height + vista.spacing));
                            llegada.entrar(lugar);
                        }
                    }
                    readonly property bool actual: modelData.valor === selector.valor
                    readonly property bool senalada: index === selector.marcada
                    // Se prende de golpe y se apaga despacio: al recorrer la lista deja estela.
                    property real luz: 0
                    readonly property real asoma: empuja.valor      // flechita que empuja el texto
                    Resorte { id: empuja; meta: fila.senalada ? 1 : 0; respuesta: 0.24; freno: fila.senalada ? 0.55 : 1 }
                    onSenaladaChanged: { prender.stop(); apagar.stop(); senalada ? prender.start() : apagar.start(); }
                    NumberAnimation { id: prender; target: fila; property: "luz"; to: 1; duration: Movimiento.ms(60) }
                    NumberAnimation { id: apagar; target: fila; property: "luz"; to: 0; duration: Movimiento.ms(500); easing.type: Easing.OutCubic }

                    width: vista.width
                    height: selector.listaSinFondo ? 30 : 28

                  Item {
                    id: dentro
                    x: vista.holgura
                    width: contenidoLista.width - (lista.desborda ? barraLista.reserva : 0)
                    height: parent.height
                    transform: Translate {
                        x: (fila.corrida - fila.corridaLetras) + lista.recorrido(lista.topPadding + fila.y - vista.contentY + fila.height / 2)
                    }

                    Forma {
                        anchors.fill: parent   // a Tema.hueco del borde de la lista (padding)
                        id: placa
                        // En caja recta los renglones son rectos; flotando, cada uno conserva su diagonal.
                        inclinacion: selector.listaSinFondo ? Tema.inclinacion : lista.k
                        radius: Tema.radioDentro(Tema.radioForma, lista.orilla)
                        // Sin fondo de lista, cada opcion lleva el suyo, opaco y con sombra.
                        sombra: selector.listaSinFondo
                        color: {
                            const flota = selector.listaSinFondo;
                            const llena = selector.seleccion === "llena";
                            if (fila.actual) return llena ? Qt.tint(flota ? Tema.superficie : Tema.fondoAlto, Tema.alfa(Tema.acento, 0.4)) : Tema.superficie2;
                            return flota ? Tema.superficie : "transparent";
                        }
                    }
                    Forma {
                        anchors.fill: parent
                        radius: placa.radius
                        inclinacion: placa.inclinacion
                        color: selector.tarjeta ? selector.tono : Tema.alfa(selector.tono, 0.42)
                        opacity: fila.luz
                    }
                    Icono {
                        x: 2 + 6 * fila.asoma
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: fila.asoma
                        text: "󰅂"
                        tam: "chico"
                        tono: Tema.texto
                    }
                    Texto {
                        anchors.left: parent.left
                        anchors.right: marca.left
                        anchors.leftMargin: 14 + 12 * fila.asoma
                        anchors.verticalCenter: parent.verticalCenter
                        text: fila.modelData.texto
                        transform: Translate { x: fila.corridaLetras }
                        tipo: "control"
                        tono: marca.visible && !fila.senalada ? Tema.acento : Tema.texto
                    }
                    Icono {
                        id: marca
                        visible: fila.actual && selector.seleccion === "llena"
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰄬"
                        tam: "chico"
                        tono: Tema.acento
                    }
                    Suena { target: filaArea }
                    MouseArea {
                        id: filaArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: if (!selector.porTeclas) selector.marcada = fila.index
                        onPositionChanged: { selector.porTeclas = false; selector.marcada = fila.index; }
                        onExited: if (!selector.porTeclas && selector.marcada === fila.index) selector.marcada = -1
                        onClicked: selector.escoger(fila.modelData)
                    }
                  }
                }

                // Al abrir, que se vea la opcion actual.
                Component.onCompleted: {
                    for (let i = 0; i < selector.opciones.length; i++)
                        if (selector.opciones[i].valor === selector.valor) positionViewAtIndex(i, ListView.Center);
                }
            }

            // Riel y pulgar inclinados.
            // A Tema.hueco del borde (el padding) y el contenido a Tema.hueco de la barra.
            Item {
                id: barraLista
                visible: lista.desborda
                opacity: Math.pow(Math.min(1, lista.crece), 5)      // llega con las opciones, no antes
                x: recorte.holgura
                width: contenidoLista.width
                height: vista.height
                readonly property real reserva: pulgar.grosor + 3
                BarraScroll {
                    id: pulgar
                    anchors.fill: parent
                    grosor: 7
                    minimoPulgar: 24
                    inclinacion: lista.k
                    conRiel: false          // osu! no dibuja el riel
                    recorrido: y => lista.recorrido(lista.topPadding + y)
                    parte: vista.height / Math.max(1, vista.contentHeight)
                    avance: vista.contentY / Math.max(1, vista.contentHeight - vista.height)
                    activa: vista.moving
                }
            }
            }
        }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: selector.habilitado
    Keys.onPressed: e => Tema.tecla(e, selector, () => { if (selector.habilitado) selector.abrir(); })
    Enfoque {}
}
