import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo
import "util.js" as Util

// Rejilla de emojis del buscador (texto que empieza con ":"). Solo existe mientras se busca uno:
// emojis.json (lo hace emojis.py) se lee al crearse y se suelta al salir.
Rectangle {
    id: rejilla
    property string texto
    property var datos
    readonly property int columnas: 6
    function mover(n) { malla.currentIndex = Math.max(0, Math.min(malla.count - 1, malla.currentIndex + n)); }
    function actual() { return hallados[malla.currentIndex]?.[0] ?? ""; }

    FileView { id: archivo; path: Quickshell.shellPath("modulos/aplicaciones/emojis.json"); blockLoading: true }
    readonly property var todos: { try { return JSON.parse(archivo.text()); } catch (e) { return []; } }
    // Todas las palabras deben empezar alguna de las suyas. Primero los mas usados, luego palabra entera.
    readonly property var hallados: {
        const usos = datos.guardado.emojis ?? {};
        const busca = Util.plano(texto.slice(1)).split(/\s+/).filter(p => p);
        const van = [];
        todos.forEach((e, i) => {
            const suyas = " " + e[2] + " ";
            if (busca.every(p => suyas.includes(" " + p)))
                van.push([e, usos[e[0]] ?? 0, busca.filter(p => suyas.includes(" " + p + " ")).length, i]);
        });
        van.sort((a, b) => b[1] - a[1] || b[2] - a[2] || a[3] - b[3]);
        return van.slice(0, 198).map(x => x[0]);
    }
    onHalladosChanged: { malla.currentIndex = 0; malla.positionViewAtBeginning(); }
    signal elegido

    height: 468
    radius: 12
    color: Tema.fondoMedio
    MouseArea { anchors.fill: parent }

    GridView {
        id: malla
        anchors.fill: parent
        anchors.margins: 14
        clip: true
        model: rejilla.hallados
        cellWidth: width / rejilla.columnas
        cellHeight: 88
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        delegate: Item {
            id: celda
            required property var modelData
            required property int index
            width: malla.cellWidth
            height: malla.cellHeight
            Accessible.role: Accessible.Button
            Accessible.name: "Copiar " + modelData[1]
            Rectangle {
                anchors.fill: parent
                anchors.margins: 5
                radius: 10
                color: celda.GridView.isCurrentItem ? Tema.superficie2 : Tema.superficie
                border.width: 2
                border.color: celda.GridView.isCurrentItem ? Tema.girar("#4ebfff") : "transparent"
                Text { anchors.centerIn: parent; textFormat: Text.PlainText; text: celda.modelData[0]; font.pixelSize: 36; renderType: Text.NativeRendering }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { malla.currentIndex = celda.index; rejilla.elegido(); }
            }
        }
    }
    Letra {
        visible: rejilla.hallados.length === 0
        anchors.centerIn: parent
        text: "Nada coincide"
        osu: 22
        peso: Font.DemiBold
        tono: Tema.contenido
    }
    Letra {
        anchors.top: parent.bottom
        anchors.topMargin: 10
        readonly property var e: rejilla.hallados[malla.currentIndex]
        visible: e !== undefined
        textFormat: Text.PlainText
        text: e ? e[1] + " · Enter copia" : ""
        osu: 16
        peso: Font.DemiBold
        tono: Tema.contenido
    }
}
