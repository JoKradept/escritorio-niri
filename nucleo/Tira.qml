import QtQuick
import qs.nucleo

// Tira de pildoritas de color, como las dificultades de osu! ("◉ ▮▮▮▮ +8").
//   Tira { elementos: [{ tono: Tema.azul, texto: "Web" }, ...]; actual: 0; onPulsado: i => ... }
// La actual se ensancha. Si no caben (`maximo`) salen "+n" y la ventana se recorre para que
// la actual siempre se vea. `vacio: true` en un elemento lo dibuja solo de contorno.
Row {
    id: tira

    property var elementos: []
    property int actual: -1
    property int maximo: 8
    property string icono: ""               // circulo de la izquierda (opcional)
    property bool pulsable: true
    property bool chica: false              // las del carrusel: 7 x 12, y las vacias 5 x 10 a media luz
    signal pulsado(int indice)

    readonly property int visibles: Math.min(maximo, elementos.length)
    readonly property int sobran: elementos.length - visibles
    // Primera que se ve: se recorre lo minimo para que la actual quede adentro.
    property int primera: 0
    function acomodar() {
        // Cuentas propias: al cambiar la lista, `visibles` y `sobran` aun tienen lo anterior.
        const total = elementos.length, caben = Math.min(maximo, total);
        let p = Math.min(primera, total - caben);
        if (actual >= 0 && actual < total) {
            if (actual < p) p = actual;
            else if (actual >= p + caben) p = actual - caben + 1;
        }
        primera = Math.max(0, p);
    }
    onActualChanged: acomodar()
    onElementosChanged: acomodar()
    onMaximoChanged: acomodar()
    Component.onCompleted: acomodar()

    spacing: 6
    height: 24

    Rectangle {
        visible: tira.icono !== ""
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        radius: 11
        color: "transparent"
        border.width: 2
        border.color: Tema.texto
        Icono { anchors.centerIn: parent; text: tira.icono; tam: "chico"; tono: Tema.texto }
    }

    Row {
        height: parent.height
        Repeater {
            model: tira.visibles
            Item {
                id: pieza
                required property int index
                readonly property int indice: tira.primera + index
                readonly property var dato: tira.elementos[indice] ?? ({})
                readonly property bool esActual: indice === tira.actual
                readonly property color tono: dato.tono ?? Tema.azul
                // El hueco entre pildoras es parte de la zona de clic: no hay puntos muertos.
                width: pildora.width + (tira.chica ? 1 : 4)
                height: parent.height

                Rectangle {
                    id: pildora
                    readonly property bool hueca: pieza.dato.vacio === true && !tira.chica
                    anchors.centerIn: parent
                    width: tira.chica ? (pieza.dato.vacio ? 5 : 7) : Math.max(4, ancho.valor)
                    height: tira.chica ? (pieza.dato.vacio ? 10 : 12) : alto.valor
                    Resorte { id: ancho; meta: pieza.esActual ? 20 : 8; tipo: "vivo" }
                    Resorte { id: alto; meta: area.pressed ? 12 : area.containsMouse ? 20 : 15; tipo: "vivo" }
                    radius: Math.min(4, width / 2)
                    color: hueca ? Tema.alfa(pieza.tono, 0.12) : pieza.tono
                    border.width: hueca ? 1.5 : 0
                    border.color: pieza.tono
                    opacity: tira.chica ? (pieza.dato.vacio ? 0.5 : 1) : tira.actual < 0 || pieza.esActual || area.containsMouse ? 1 : 0.7
                    Behavior on color { Tinte {} }
                    Behavior on opacity { Fundido {} }
                }
                Suena { target: area }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: tira.pulsable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tira.pulsado(pieza.indice)
                }
                Globo { visible: area.containsMouse; texto: pieza.dato.texto ?? "" }
            }
        }
    }

    Loader {
        active: tira.sobran > 0
        visible: active
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: Contador { texto: "+" + tira.sobran; tipo: "mini"; tono: Tema.textoSuave }
    }
}
