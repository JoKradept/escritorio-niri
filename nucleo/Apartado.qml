import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Seccion de una barra lateral (Lateral), como las de la configuracion de osu! (SettingsSection): raya
// oscura arriba, titulo grande y debajo sus controles. Las que no son la activa se atenuan.
//   Apartado { titulo: "Audio"; icono: "..."; Subtitulo { text: "Volumen" } ...controles... }
//   (sin controles solo encabeza: no se marca y un clic lleva a su primera subseccion)
//   Apartado { parte: true; titulo: "Salida"; ...controles... }     metida debajo de la anterior
Item {
    id: apartado

    property string titulo: ""
    property string icono: ""              // sale en el indice de Lateral
    property bool parte: false             // subseccion: en el indice va mas chica y metida
    readonly property bool esApartado: true
    readonly property bool soloTitulo: cuerpo.children.length <= 1
    readonly property bool encima: raton.hovered
    property bool resaltado: false         // la activa: la pone Lateral
    default property alias contenido: cuerpo.data

    // Buscador de Lateral: se quedan los controles cuya etiqueta contiene lo escrito (sin importar
    // acentos), o todos si coincide el titulo de la seccion.
    property string busca: ""
    function llano(t) { return ("" + t).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    // Un control que a veces no aplica lo dice con `property bool disponible` (no con `visible`).
    function casa(control) {
        if (control.disponible === false) return false;
        const b = llano(busca.trim());
        if (b === "" || llano(titulo).includes(b)) return true;
        return llano((control.etiqueta ?? control.izquierda ?? "") + " " + (control.palabras ?? "")).includes(b);
    }
    property var controles: []             // los que tienen etiqueta
    property bool disponible: true         // false: ni la seccion ni su renglon del indice salen
    readonly property bool coincide: disponible && (busca.trim() === "" || llano(titulo).includes(llano(busca.trim())) || controles.some(c => casa(c)))
    visible: coincide
    // Lugar para el ↺ que se asoma a la derecha de un control. Va dentro de `cuerpo` (como margen de cada
    // control): lo que sobresale de `cuerpo` se dibuja pero Qt 6.12 no siempre le entrega los clics.
    readonly property int asoma: 22
    function anotar() {
        for (const c of cuerpo.children) c.Layout.rightMargin = asoma;
        const hay = Array.from(cuerpo.children).filter(c => c.etiqueta !== undefined || c.izquierda !== undefined);
        for (const c of hay) if (!controles.includes(c)) c.visible = Qt.binding(() => apartado.casa(c));
        controles = hay;
    }

    HoverHandler { id: raton }
    signal elegido                         // clic cuando no es la activa: Lateral se desplaza hasta aqui

    Layout.fillWidth: true
    implicitWidth: cuerpo.implicitWidth + 34
    implicitHeight: cuerpo.implicitHeight + 64

    Rectangle { width: parent.width; height: 2; color: Tema.panel.fondoAlto }
    ColumnLayout {
        id: cuerpo
        x: 12
        y: 24
        width: parent.width - 12
        spacing: 4
        onChildrenChanged: apartado.anotar()
        Component.onCompleted: apartado.anotar()

        Letra { Layout.bottomMargin: 2; text: apartado.titulo; osu: 30; peso: Font.Medium }
    }
    // Las demas se ven tras un velo del color de fondo, y un clic en ellas solo las elige.
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 2
        color: Tema.panel.fondo
        opacity: apartado.resaltado || apartado.soloTitulo ? 0 : apartado.encima ? 0.5 : 0.8
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
        MouseArea { anchors.fill: parent; enabled: !apartado.resaltado; onClicked: apartado.elegido() }
    }
}
