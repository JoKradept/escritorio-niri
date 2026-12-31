import QtQuick
import QtQuick.Effects
import qs.nucleo

// Texto cuyos digitos ruedan al cambiar, como un contador mecanico. Lo que no es digito
// (%, coma, letras) se muestra fijo. Giran hacia adelante si el numero sube y hacia atras si
// baja: de 59 a 00 el 9 pasa al 0 de al lado, sin regresar por todos.
// La letra sale de `tipo`; `tam` y `peso` la ajustan.
Row {
    id: contador

    property string texto: ""
    property string tipo: "control"
    property color tono: Tema.texto
    property real tam: Tema.tipos[tipo].tam
    property int peso: Tema.tipos[tipo].peso
    layoutDirection: Qt.RightToLeft         // contados desde la derecha: las unidades siempre son las unidades
    // Sentido del giro: compara con el texto anterior (se guarda al terminar el turno).
    property string previo: ""
    Component.onCompleted: previo = texto
    function numero(t) { return Number(t.replace(/[^0-9]/g, "")); }
    function sube() { return numero(texto) >= numero(previo); }

    onTextoChanged: Qt.callLater(() => contador.previo = contador.texto)
    Rectangle {
        id: orillas
        visible: false
        layer.enabled: true
        width: muestra.implicitWidth
        height: muestra.implicitHeight
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.3; color: "white" }
            GradientStop { position: 0.7; color: "white" }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Texto {
        id: muestra
        visible: false
        text: "0"
        font.pixelSize: contador.tam
        font.weight: contador.peso
    }

    Repeater {
        model: contador.texto.length
        Item {
            id: celda
            required property int index
            readonly property string c: contador.texto.charAt(contador.texto.length - 1 - index)
            readonly property bool digito: c >= "0" && c <= "9"
            width: digito ? muestra.implicitWidth : fijo.implicitWidth
            height: muestra.implicitHeight
            clip: digito
            // El digito que rueda se desvanece arriba y abajo en vez de cortarse de golpe. Solo ese lleva el
            // efecto: pasa por una imagen y se ve borroso, y en el reloj los demas lo harian cada segundo.
            property bool rodando: false
            Timer { id: quieto; interval: 420; onTriggered: celda.rodando = false }
            layer.enabled: rodando
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: orillas
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
            property bool lista: false      // al crearse aparece en su lugar, sin girar desde 0
            property int vuelta: 0
            Component.onCompleted: { if (digito) vuelta = Number(c); lista = true; }
            onCChanged: {
                if (!digito) return;
                if (lista) { rodando = true; quieto.restart(); }
                const antes = ((vuelta % 10) + 10) % 10, nuevo = Number(c);
                if (!lista || !contador.sube()) vuelta -= (antes - nuevo + 10) % 10;
                else vuelta += (nuevo - antes + 10) % 10;
            }

            Texto {
                id: fijo
                visible: !celda.digito
                text: celda.c
                font.pixelSize: contador.tam
                font.weight: contador.peso
                tono: contador.tono
            }
            Column {
                visible: celda.digito
                // `vuelta` crece sin limite y se dibuja su resto entre 10; asi 9 y 0 son vecinos.
                y: -(((giro.valor % 10) + 10) % 10) * celda.height
                ResorteLento { id: giro; meta: celda.vuelta; tipo: "agil"; animar: celda.lista; minimo: 0.01 }
                Repeater {
                    model: 11
                    Texto {
                        required property int index
                        width: celda.width
                        height: celda.height
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideNone
                        text: index % 10
                        font.pixelSize: contador.tam
                        font.weight: contador.peso
                        tono: contador.tono
                    }
                }
            }
        }
    }
}
