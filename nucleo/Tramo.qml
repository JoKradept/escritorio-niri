import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Tramo: seccion en paralelogramo para lo que cae en diagonal (ver Cascada).
//   ┌ TITULO ................. [accesorios] ☰ ┐   la orilla de arriba no se mueve nunca:
//    ╲  fila                                  ╲  plegar o crecer solo cambia el alto, no el ancho.
//     ╲   fila (cada fila se corre por la diagonal)
// Color solido Tema.fondoGrupo (el de los paneles de ajustes de osu!). `crece` 0..1 lo pone Cascada
// al abrir: el tramo se destapa hacia abajo y las filas aparecen conforme las alcanza.
Item {
    id: tramo

    property string titulo: ""
    property bool abierto: true
    property color tono: Tema.rosa
    property real crece: 1
    default property alias contenido: cuerpo.data
    property alias accesorios: accesorios.data
    readonly property bool esTramo: true

    readonly property real k: Tema.inclinacion
    readonly property int altoEncabezado: 40
    readonly property int relleno: 12
    Resorte { id: pliegue; meta: tramo.abierto ? 1 : 0; tipo: "suave" }
    // Alto ya abierto (sin la animacion de entrada): Cascada lo usa para medir la ventana de una vez.
    readonly property real altoLleno: altoEncabezado + (abierto ? cuerpo.implicitHeight + relleno : 0)

    Layout.fillWidth: true
    implicitWidth: 400
    implicitHeight: crece * (altoEncabezado + (cuerpo.implicitHeight + relleno) * Math.max(0, pliegue.valor))

    // Fondo: la orilla de arriba va de 0 a width; la de abajo se corre k*alto a la izquierda.
    // (Forma se inclina sobre su centro: se recorre medio alto para fijar la de arriba.)
    Forma {
        visible: tramo.height > 1
        x: -tramo.k * height / 2
        width: tramo.width
        height: tramo.height
        radius: Tema.radioForma
        color: Tema.fondoGrupo
        sombra: true
    }

    // ---- encabezado
    Item {
        id: encabezado
        width: tramo.width
        height: tramo.altoEncabezado
        opacity: Math.min(1, tramo.crece * 2.5)
        transform: Translate { x: -tramo.k * tramo.altoEncabezado / 2 }
        Forma {
            x: 14; y: 13; width: 4; height: 14
            radius: 1
            color: tramo.tono
        }
        Texto {
            x: 26
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 44 - accesorios.width - 8
            text: tramo.titulo.toUpperCase()
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 11
            tipo: "opcion"
            font.pixelSize: 16
            font.weight: Font.Black
            tono: Tema.texto
            elide: Text.ElideRight
        }
        Suena { target: zona; clic: false }
        MouseArea {
            id: zona
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { tramo.abierto = !tramo.abierto; Sonidos.toca(tramo.abierto ? "dropdown-open" : "dropdown-close"); }
        }
        RowLayout {
            id: accesorios
            anchors.right: parent.right
            anchors.rightMargin: 44
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
        }
        Icono {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: "󰍜"
            tam: "grande"
            tono: zona.containsMouse ? Tema.texto : Tema.textoSuave
            rotation: gira.valor
            Resorte { id: gira; meta: tramo.abierto ? 0 : -90; tipo: "vivo" }
            Behavior on tono { Tinte {} }
        }
    }

    // ---- filas: cada una corrida por la diagonal; aparecen conforme el tramo las alcanza
    ColumnLayout {
        id: cuerpo
        x: tramo.relleno
        y: tramo.altoEncabezado
        width: tramo.width - 2 * tramo.relleno
        spacing: 6
        enabled: tramo.abierto
    }
    function corrida(c) { return -k * (altoEncabezado + c.y + c.height / 2); }
    function asomo(c) {
        const arriba = altoEncabezado + c.y;
        return Math.max(0, Math.min(1, (tramo.height - arriba) / Math.max(1, c.height)));
    }
    Component { id: correr; Translate { property Item pieza; x: tramo.corrida(pieza) } }
    property var hechos: []
    function preparar() {
        for (const c of cuerpo.children) {
            if (hechos.includes(c)) continue;
            hechos.push(c);
            c.transform = [correr.createObject(c, { pieza: c })];
            c.opacity = Qt.binding(() => tramo.asomo(c));
        }
    }
    Connections { target: cuerpo; function onChildrenChanged() { tramo.preparar(); } }
    Component.onCompleted: preparar()
}
