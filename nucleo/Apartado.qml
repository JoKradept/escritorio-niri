import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Seccion de una barra lateral (Lateral), como las de la configuracion de osu!: raya
// oscura arriba, titulo grande y debajo sus controles. La activa se aclara; las demas se atenuan.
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
    readonly property int asoma: 26
    function anotar() {
        for (const c of cuerpo.children) c.Layout.rightMargin = asoma;
        const hay = Array.from(cuerpo.children).filter(c => c.etiqueta !== undefined || c.izquierda !== undefined);
        for (const c of hay) if (!controles.includes(c)) c.visible = Qt.binding(() => apartado.casa(c));
        controles = hay;
    }

    HoverHandler { id: raton }

    Layout.fillWidth: true
    implicitWidth: columna.implicitWidth
    implicitHeight: columna.implicitHeight

    Rectangle {
        anchors.fill: parent
        color: apartado.resaltado ? Qt.lighter(Tema.fondo, 1.22) : Tema.alfa(Tema.fondo, 0)
        Behavior on color { Tinte {} }
    }
    ColumnLayout {
        id: columna
        anchors.fill: parent
        spacing: 0

        Rectangle { Layout.fillWidth: true; implicitHeight: 2; color: Qt.darker(Tema.fondoAlto, 1.35) }
        Item {
            Layout.fillWidth: true
            implicitWidth: cuerpo.implicitWidth + 70 - apartado.asoma
            implicitHeight: cuerpo.implicitHeight + 48

            ColumnLayout {
                id: cuerpo
                anchors.fill: parent
                anchors.margins: 24
                anchors.rightMargin: 46 - apartado.asoma
                spacing: 10
                onChildrenChanged: apartado.anotar()
                Component.onCompleted: apartado.anotar()

                Texto { Layout.bottomMargin: apartado.soloTitulo ? 0 : 4; text: apartado.titulo; tipo: "titulo"; font.pixelSize: 28; font.weight: Font.Medium }
            }
            // Atenuada: un velo del color de fondo. Con `opacity` lo encimado se transparenta, y en una capa
            // lo que se mueve adentro se dibuja dos veces.
            Rectangle {
                anchors.fill: parent
                color: Tema.fondo
                opacity: apartado.resaltado || apartado.soloTitulo ? 0 : 0.65
                visible: opacity > 0
                Behavior on opacity { Fundido {} }
            }
        }
    }
}
