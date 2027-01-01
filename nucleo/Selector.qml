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
    // Con `etiqueta` es el FormDropdown de osu!, para los ajustes: recto, etiqueta arriba, valor abajo, y la
    // lista en su propia caja con contorno. El que la acomoda deja `Layout.bottomMargin: empuje` para que
    // la lista abierta empuje lo de abajo en vez de taparlo, como en la configuracion de osu!.
    property string etiqueta: ""
    property string palabras: ""         // otras palabras con las que lo encuentra el buscador de los ajustes
    property var predeterminado: undefined      // en tarjeta: asoma el ↺ cuando es otro
    readonly property bool tarjeta: etiqueta !== ""
    property color tono: tarjeta ? Tema.panel.orilla : Tema.azul
    readonly property real inclinacion: tarjeta ? 0 : Tema.inclinacion      // tambien para Enfoque
    readonly property real empuje: tarjeta ? lista.crece * (lista.altoFinal + lista.separa) : 0
    property real radio: tarjeta ? 5 : 7
    property bool sombra: false
    // Relieve estilo osu!: degradado afuera y la pildora un hueco mas chica adentro.
    property bool relieve: false
    readonly property real huecoRelieve: relieve ? Tema.huecoRelieve : 0
    readonly property real radioDentro: relieve ? Tema.radioDentro(radio, huecoRelieve) : radio
    // Lista sin fondo: cada opcion flota con su propio fondo.
    property bool listaSinFondo: false
    // Lista recta: la pildora sigue inclinada, pero las opciones bajan alineadas en vez de seguir
    // la diagonal. Para listas largas o cerca de la orilla izquierda de la pantalla.
    property bool listaRecta: tarjeta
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
    property bool usado: false              // las opciones se crean la primera vez que se abre
    property bool abierto: false            // desde que empieza a abrirse hasta que empieza a cerrarse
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
    implicitHeight: tarjeta ? letrero.implicitHeight + 37 : 30
    opacity: habilitado || tarjeta ? 1 : 0.4

    Asomo {
        mostrar: selector.tarjeta && selector.habilitado && selector.predeterminado !== undefined && selector.predeterminado !== selector.valor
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
    FondoRenglon { visible: selector.tarjeta; anchors.fill: parent; encima: area.containsMouse; enfocado: selector.abierto; apagado: !selector.habilitado }
    Forma {
        id: fondo
        visible: !selector.tarjeta
        anchors.fill: parent
        anchors.margins: selector.huecoRelieve
        radius: selector.radioDentro
        sombra: selector.sombra && !selector.relieve
        color: selector.titulo !== "" ? (area.containsMouse && !selector.abierto ? "#4d8cb3" : Tema.fondo)
             : area.containsMouse || selector.abierto ? Tema.superficie2 : Tema.superficie
        Behavior on color { Tinte {} }
    }

    // Tramo claro del titulo, pegado a la izquierda (ShearedDropdown de osu!).
    Item {
        id: tramoTitulo
        visible: selector.titulo !== ""
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: visible ? textoTitulo.implicitWidth + 28 : 0

        Forma {
            anchors.fill: parent
            anchors.leftMargin: selector.huecoRelieve
            anchors.topMargin: selector.huecoRelieve
            anchors.bottomMargin: selector.huecoRelieve
            radius: selector.radioDentro   // al ras del fondo: mismo radio
            color: Tema.superficie
        }
        Texto {
            id: textoTitulo
            anchors.centerIn: parent
            text: selector.titulo
            font.pixelSize: Tema.letraOsu(16)
            font.weight: Font.Bold
            font.letterSpacing: -0.25
        }
    }

    Texto {
        anchors.left: tramoTitulo.right
        anchors.right: flecha.left
        anchors.leftMargin: selector.tarjeta ? 9 : selector.titulo !== "" ? 8 : 14
        anchors.rightMargin: 4
        y: selector.tarjeta ? selector.height - 10 - height : (selector.height - height) / 2
        visible: !cursorTexto.visible
        text: selector.textoActual
        tipo: "control"
        font.pixelSize: selector.tarjeta ? Tema.letraOsu(16) : Tema.tipos.control.tam
        tono: selector.habilitado || !selector.tarjeta ? Tema.texto : Tema.panel.borde
        style: selector.tarjeta ? Text.Normal : Text.Raised
        styleColor: "#33000000"
        font.weight: selector.tarjeta ? Font.Medium : Tema.tipos.control.peso
    }
    Rotulo { id: letrero; visible: selector.tarjeta; x: 9; y: 9; width: flecha.x - 14; texto: selector.etiqueta; tono: selector.habilitado ? Tema.panel.contenido : Tema.panel.borde }
    Row {
        id: cursorTexto
        visible: selector.abierto && (selector.buscable && !selector.tarjeta || selector.busca !== "")
        anchors.left: tramoTitulo.right
        anchors.leftMargin: selector.tarjeta ? 9 : 16
        y: selector.tarjeta ? selector.height - 10 - height : (selector.height - height) / 2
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
        anchors.rightMargin: selector.tarjeta ? 14 : 9
        y: selector.tarjeta ? selector.height - 9 - height : (selector.height - height) / 2
        text: "󰅀"
        tono: Tema.texto
        font.weight: Font.Bold
        scale: selector.tarjeta ? 1.3 : 0.85
        property real cara: selector.abierto ? -1 : 1       // se voltea de cabeza
        Behavior on cara { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
        transform: Scale { origin.y: flecha.height / 2; yScale: flecha.cara }
    }

    Suena { target: area; clic: false }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: selector.habilitado
        cursorShape: Qt.PointingHandCursor
        onClicked: selector.abierto ? lista.close() : lista.open()
    }

    // Lista: sale debajo de toda la pildora, titulo incluido (como en osu!). Sigue la diagonal; si no caben todas las
    // opciones se desplaza, con riel y pulgar inclinados (igual que Seccion).
    Popup {
        id: lista
        scale: selector.escala
        transformOrigin: Popup.TopLeft
        // La lista continua la diagonal de la pildora: se corre a la izquierda lo que la
        // inclinacion empuja su borde de arriba (centro de la lista vs. centro de la pildora).
        // Borde de arriba de la lista = borde de abajo de la pildora.
        // Su borde derecho sigue la diagonal del borde derecho de la pildora; es justo del ancho de
        // toda la pildora (titulo y valor): su orilla de arriba coincide con la de abajo de la pildora.
        // Recta: cae justo debajo del borde de abajo de la pildora.
        x: selector.width - width - (selector.listaRecta ? selector.inclinacion * selector.height / 2 : k * (height / 2 + selector.height / 2 + 2))
        // Un clic en la pildora no cuenta como "afuera": lo maneja su MouseArea (abre/cierra).
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        readonly property real separa: selector.tarjeta ? 5 : 2
        y: selector.height + separa
        width: Math.max(selector.width, selector.anchoLista)
        // Al abrir crece hacia abajo (`crece` 0 -> 1) mientras aparece, como en osu!; al cerrar se
        // recoge. El contenido ya tiene su alto final: solo se va destapando.
        readonly property real altoFinal: ajusta.valor
        Resorte { id: ajusta; tipo: "agil"; animar: lista.opened; meta: Math.min(Math.max(30, vista.contentHeight) + 2 * lista.colchon + lista.topPadding + lista.bottomPadding, lista.tope) }
        readonly property real tope: selector.tarjeta ? 200 : 268
        property real crece: 0
        height: altoFinal * crece
        NumberAnimation { id: abrirse; target: lista; property: "crece"; to: 1; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
        NumberAnimation { id: recogerse; target: lista; property: "crece"; to: 0; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
        onAboutToShow: { vista.preparar(); selector.busca = ""; selector.marcada = -1; selector.porTeclas = false; recogerse.stop(); abrirse.start(); selector.abierto = true; Sonidos.toca("dropdown-open"); }
        onAboutToHide: { abrirse.stop(); recogerse.start(); selector.abierto = false; Sonidos.toca("dropdown-close"); }
        // Como osu!: renglones casi al ras de la orilla. La lista sin fondo conserva su hueco.
        readonly property real orilla: selector.listaSinFondo ? Tema.hueco : 2
        padding: selector.tarjeta ? 9 : orilla
        topPadding: selector.tarjeta ? 2.5 : orilla
        readonly property real colchon: selector.tarjeta ? 5.5 : 0     // se va con las opciones al desplazarlas
        bottomPadding: topPadding

        readonly property real k: selector.listaRecta ? 0 : Tema.inclinacion
        // Recorrido horizontal a la altura `y` de la lista (medida desde arriba del popup).
        function recorrido(y) { return -k * (y - height / 2); }
        readonly property bool desborda: vista.contentHeight + 2 * colchon + topPadding + bottomPadding > tope + 1

        enter: Transition {
            NumberAnimation { property: "opacity"; to: 1; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Movimiento.ms(300); easing.type: Easing.OutQuint }
        }

        background: Forma {
            inclinacion: lista.k
            visible: !selector.listaSinFondo
            radius: selector.radio
            color: selector.tarjeta ? Tema.panel.fondo : Tema.fondo   // opaco (no se ve lo de atras)
            border.width: selector.tarjeta ? 2.5 : 0
            border.color: Tema.panel.acento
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
                topMargin: lista.colchon
                bottomMargin: lista.colchon
                model: selector.usado ? selector.vistas : []
                boundsBehavior: Flickable.StopAtBounds
                spacing: selector.listaSinFondo ? Tema.hueco : 0

                // ListView acomoda el delegado en x = 0: el contenido va en `dentro`,
                // recorrido por la holgura y por la diagonal.
                delegate: Item {
                    id: fila
                    required property var modelData
                    required property int index
                    readonly property bool actual: modelData.valor === selector.valor
                    readonly property bool senalada: index === selector.marcada
                    // Se prende de golpe y se apaga despacio: al recorrer la lista deja estela.
                    property real luz: 0
                    readonly property real asoma: empuja.valor      // la flechita de la izquierda
                    Resorte { id: empuja; meta: fila.senalada ? 1 : 0; dura: fila.senalada ? 400 : 200 }
                    onSenaladaChanged: { prender.stop(); apagar.stop(); senalada ? prender.start() : apagar.start(); }
                    NumberAnimation { id: prender; target: fila; property: "luz"; to: 1; duration: Movimiento.ms(100); easing.type: Easing.OutQuint }
                    NumberAnimation { id: apagar; target: fila; property: "luz"; to: 0; duration: Movimiento.ms(600); easing.type: Easing.OutQuint }

                    width: vista.width
                    height: selector.listaSinFondo ? 30 : selector.tarjeta ? 20 : 28

                  Item {
                    id: dentro
                    x: vista.holgura
                    width: contenidoLista.width - (lista.desborda && !selector.tarjeta ? barraLista.reserva : 0)
                    height: parent.height
                    transform: Translate {
                        x: lista.recorrido(lista.topPadding + fila.y - vista.contentY + fila.height / 2)
                    }

                    Forma {
                        anchors.fill: parent   // a Tema.hueco del borde de la lista (padding)
                        id: placa
                        // En caja recta los renglones son rectos; flotando, cada uno conserva su diagonal.
                        inclinacion: selector.listaSinFondo ? Tema.inclinacion : lista.k
                        radius: selector.tarjeta ? 5 : Tema.radioDentro(Tema.radioForma, lista.orilla)
                        // Sin fondo de lista, cada opcion lleva el suyo, opaco y con sombra.
                        sombra: selector.listaSinFondo
                        color: {
                            const flota = selector.listaSinFondo;
                            const llena = selector.seleccion === "llena";
                            if (fila.actual) return llena ? Qt.tint(flota ? Tema.superficie : Tema.fondoAlto, Tema.alfa(Tema.acento, 0.4)) : selector.tarjeta ? Tema.panel.superficie : Tema.superficie2;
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
                        x: 3 * fila.asoma
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: fila.asoma
                        text: "󰅂"
                        tam: "chico"
                        tono: Tema.texto
                    }
                    Texto {
                        anchors.left: parent.left
                        anchors.right: marca.left
                        anchors.leftMargin: selector.tarjeta ? 17 : 15
                        anchors.verticalCenter: parent.verticalCenter
                        text: fila.modelData.texto
                        font.pixelSize: selector.tarjeta ? Tema.letraOsu(16) : Tema.tipos.control.tam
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
                function preparar() {
                    if (selector.usado) return;
                    selector.usado = true;
                    forceLayout();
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
                width: contenidoLista.width + (selector.tarjeta ? 5.5 : 0)
                height: vista.height
                readonly property real reserva: pulgar.grosor + 3
                BarraScroll {
                    id: pulgar
                    anchors.fill: parent
                    grosor: selector.tarjeta ? 9 : 7
                    minimoPulgar: 24
                    inclinacion: lista.k
                    conRiel: false          // osu! no dibuja el riel
                    recorrido: y => lista.recorrido(lista.topPadding + y)
                    parte: vista.height / Math.max(1, vista.contentHeight + 2 * lista.colchon)
                    avance: (vista.contentY + lista.colchon) / Math.max(1, vista.contentHeight + 2 * lista.colchon - vista.height)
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
