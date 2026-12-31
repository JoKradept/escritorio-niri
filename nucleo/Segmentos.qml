import QtQuick
import qs.nucleo

// Grupo de botones donde solo uno esta elegido.
// opciones: [{ valor: ..., texto: "...", icono: "" (opcional) }]
Item {
    id: grupo

    property var opciones: []
    property var valor
    property bool habilitado: true
    property real radio: Tema.radioForma
    // Tipo "relieve" estilo osu!: degradado afuera y el grupo un hueco mas chico adentro;
    // las opciones van a 2 px de la capa de adentro (con el hueco normal su radio quedaba recto).
    property bool relieve: false
    readonly property real huecoRelieve: relieve ? Tema.huecoRelieve : 0
    readonly property real radioDentro: relieve ? Tema.radioDentro(radio, huecoRelieve) : radio
    readonly property real huecoOpcion: relieve ? 2 : Tema.hueco
    readonly property real huecoTotal: huecoOpcion + huecoRelieve
    signal elegido(var valor)

    implicitWidth: fila.implicitWidth + 2 * huecoTotal
    implicitHeight: 34 + 2 * huecoRelieve
    opacity: habilitado ? 1 : 0.4

    // Capa de afuera del relieve.
    Relieve {
        visible: grupo.relieve
        anchors.fill: parent
        radius: grupo.radio
    }
    Forma {
        anchors.fill: parent
        anchors.margins: grupo.huecoRelieve
        radius: grupo.radioDentro
        color: Tema.superficie
    }

    // Indicador: uno solo que se desliza a la opcion elegida. El lado de adelante llega antes
    // que el de atras, asi que se estira en el camino.
    property Item actual: null
    property bool animar: false
    function elegirItem(it, conAnimacion) {
        animar = conAnimacion && actual !== null;
        actual = it;
    }
    Forma {
        id: indicador
        visible: grupo.actual !== null
        Orillas {
            id: orillas
            animar: grupo.animar
            izqMeta: grupo.actual ? fila.x + grupo.actual.x : 0
            derMeta: grupo.actual ? fila.x + grupo.actual.x + grupo.actual.width : 0
        }
        x: orillas.izq
        width: orillas.ancho
        y: grupo.huecoTotal
        height: grupo.height - 2 * grupo.huecoTotal
        // Excepcion a la regla (pedida): en relieve, un poco mas redondeado.
        radius: Tema.radioDentro(grupo.radioDentro, grupo.huecoOpcion) + (grupo.relieve ? 2 : 0)
        color: Tema.alfa(Tema.acento, Tema.fichaRelleno)
        border.width: Tema.fichaBorde
        border.color: Tema.acento
    }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            model: grupo.opciones

            Item {
                id: opcion
                required property var modelData
                readonly property bool elegida: modelData.valor === grupo.valor
                onElegidaChanged: if (elegida) grupo.elegirItem(opcion, true)
                Component.onCompleted: if (elegida) grupo.elegirItem(opcion, false)

                width: Math.max(46, contenido.implicitWidth + 24)
                height: grupo.height - 2 * grupo.huecoTotal

                Forma {
                    anchors.fill: parent
                    radius: Tema.radioDentro(grupo.radioDentro, grupo.huecoOpcion) + (grupo.relieve ? 2 : 0)
                    color: !opcion.elegida && area.containsMouse ? Tema.superficie2 : Tema.alfa(Tema.superficie2, 0)
                    Behavior on color { Tinte {} }
                }
                Apriete { objetivo: contenido; presionado: area.pressed; minimo: 0.9 }
                Row {
                    id: contenido
                    anchors.centerIn: parent
                    spacing: 6
                    Icono {
                        visible: (opcion.modelData.icono ?? "") !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: opcion.modelData.icono ?? ""
                        tono: opcion.elegida ? Tema.acento : Tema.textoSuave
                        Behavior on tono { Tinte {} }
                    }
                    Texto {
                        anchors.verticalCenter: parent.verticalCenter
                        text: opcion.modelData.texto
                        tipo: "boton"
                        tono: opcion.elegida ? Tema.acento : Tema.texto
                        Behavior on tono { Tinte {} }
                    }
                }
                Suena { target: area; tipo: "tabselect" }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: grupo.habilitado
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!opcion.elegida) grupo.elegido(opcion.modelData.valor)
                }
            }
        }
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: grupo.habilitado
    Keys.onPressed: e => Tema.tecla(e, grupo, null, d => { if (grupo.habilitado) grupo.elegido(Tema.vecino(grupo.opciones, grupo.valor, d)); })
    Enfoque {}
}
