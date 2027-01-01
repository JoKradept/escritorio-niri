import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Abre y cierra su contenido midiendo su altura, en lugar de `visible`: lo de abajo se recorre y nada se corta.
//   Aparece { mostrar: hayAlgo; Renglon { ... } }
// Dentro de un Cajon recien abierto ya sale desplegado (ahi manda la cascada); despues, se despliega al crearse.
Item {
    id: caja

    property bool mostrar: true
    default property alias piezas: dentro.data
    readonly property Item cuerpo: dentro
    property real fijo: -1                  // altura congelada: su contenido ya no existe (ver Vivos)
    signal fin                              // termino de irse
    readonly property bool envuelve: true   // para Llegada.lugarDe
    readonly property bool esOpcion: true

    Layout.fillWidth: true
    Layout.bottomMargin: -(parent?.spacing ?? 0) * (1 - Math.min(1, abre.valor))      // el hueco se va con el
    implicitHeight: (fijo >= 0 ? fijo : dentro.implicitHeight) * Math.max(0, abre.valor)
    visible: abre.valor > 0.004
    opacity: Math.min(1, abre.valor)
    transform: Translate { y: corre.valor }

    Resorte { id: abre; meta: caja.mostrar ? 1 : 0; dura: 300; onValorChanged: if (valor === 0 && !caja.mostrar) caja.fin() }
    Component.onCompleted: {
        if (!mostrar) return;
        for (let p = parent; p; p = p.parent)
            if (p.naciendo !== undefined) { if (!p.naciendo) { abre.saltar(0); abre.arrancar(); } break; }
    }

    // Cambio de lugar en la lista: sale de donde estaba. Si el salto es chico, solo se abrio o cerro algo arriba.
    property int lugar: -1
    property real antes: 0
    property bool movido: false
    Resorte { id: corre; meta: 0; dura: 300 }
    onLugarChanged: movido = true
    onYChanged: {
        const salto = antes - y;
        antes = y;
        if (movido && Math.abs(salto) > 20 && abre.valor > 0.99 && visible) { corre.saltar(salto + corre.valor); corre.arrancar(); }
        movido = false;
    }

    // Se recorta solo mientras se mueve, y por los lados no: ahi van la lucecita y el marco del teclado.
    Item {
        x: -16
        width: parent.width + 32
        height: parent.height
        clip: abre.valor < 0.999
        ColumnLayout { id: dentro; x: 16; width: parent.width - 32; spacing: 4 }
    }
    MouseArea { anchors.fill: parent; enabled: !caja.mostrar }      // lo que se va ya no recibe clics
}
