import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Franja de aviso: icono, texto y botones a la derecha. tono: aviso, peligro, exito, acento.
// Se muestra y se quita con `mostrar` (no con `visible`): asi entra y sale con animacion.
// Los botones van pegados al borde (hueco del tema) y heredan el radio que les toca.
Item {
    id: aviso

    property string icono: "󰋼"
    property string texto: ""
    property bool mostrar: true
    property color tono: Tema.aviso
    property real radio: Tema.radioForma
    property bool orilla: false     // contorno del tono (por defecto sin orilla)
    property alias accesorios: accesorios.data

    Layout.fillWidth: true
    readonly property real alto: Math.max(42, fila.implicitHeight + 2 * Tema.hueco)
    // Al irse cierra su lugar y lo de abajo sube. Panel usa `lugar` para cerrar tambien la
    // separacion (un Layout no deja que un hijo la reste).
    readonly property real lugar: Math.min(1, esta.lugar)
    implicitHeight: alto * lugar

    // Seccion y Panel ponen su propio transform y suman `corrida`.
    readonly property real corrida: esta.corrida
    transform: Translate { x: aviso.corrida }
    visible: esta.viva
    opacity: esta.opacidad
    enabled: mostrar
    Presencia { id: esta; mostrar: aviso.mostrar }
    // El icono da un brinquito al llegar.
    function brincar() { salta.saltar(0.4); salta.empujar(6); }
    Component.onCompleted: if (mostrar) brincar()
    Resorte { id: salta; meta: 1; respuesta: 0.34; freno: 0.42 }

    // Mientras se va conserva lo ultimo que decia, aunque quien lo usa ya haya borrado el texto.
    property string dicho: ""
    onTextoChanged: if (texto !== "") dicho = texto
    onMostrarChanged: if (mostrar) { if (texto !== "") dicho = texto; brincar(); }

  Item {
    id: hoja
    width: parent.width
    height: aviso.alto

    Forma {
        anchors.fill: parent
        radius: aviso.radio
        color: Tema.alfa(aviso.tono, 0.10)
        border.color: Tema.alfa(aviso.tono, 0.35)
        border.width: aviso.orilla ? 1 : 0
    }

    RowLayout {
        id: fila
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: Tema.hueco + 2
        spacing: 10

        Icono { id: icono; scale: salta.valor; text: aviso.icono; tam: "grande"; tono: aviso.tono }
        Texto {
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.bottomMargin: 8
            text: aviso.dicho
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            tipo: "cuerpo"
        }
        RowLayout {
            id: accesorios
            spacing: Tema.hueco
            onChildrenChanged: Tema.heredarRadio(accesorios, () => aviso.radio, () => hoja.height)
            Component.onCompleted: Tema.heredarRadio(accesorios, () => aviso.radio, () => hoja.height)
        }
    }
  }
}
