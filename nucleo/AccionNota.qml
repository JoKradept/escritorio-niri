import QtQuick
import qs.nucleo

// Boton plano de una notificacion, en paralelogramo: texto (y un icono opcional) sobre un fondo apenas marcado.
// `fuerte`: la accion principal, con el color de la app.
Item {
    id: accion
    readonly property Colores tinta: Tema.coloresDe(accion)
    property string texto: ""
    property string icono: ""
    property color tono: Tema.texto
    property bool fuerte: false
    // Sobre una superficie de color vivo: fondo negro translucido y texto oscuro (o claro si es fuerte).
    property bool sobreColor: false
    property real inclinacion: Tema.inclinacion
    property real letra: Tema.tipos.boton.tam
    // Dura (neo-brutalista): contorno del color y sombra solida corrida; al pulsar se hunde en ella.
    // Con `fuerte`, relleno del color y texto oscuro.
    property bool dura: false
    readonly property real hundido: dura ? (toque.pressed ? 3 : toque.containsMouse ? 0 : 1) : 0
    signal pulsado

    implicitWidth: fila.implicitWidth + (texto === "" ? 14 : inclinacion === 0 ? 15 : 22)
    implicitHeight: 30
    activeFocusOnTab: true
    Keys.onPressed: e => Tema.tecla(e, accion, () => accion.pulsado())

    // Sombra dura (solo en `dura`).
    Forma {
        visible: accion.dura
        x: 3; y: 3
        width: parent.width; height: parent.height
        inclinacion: accion.inclinacion
        radius: accion.inclinacion === 0 ? 5 : Tema.radioChico
        color: accion.tono
    }
    Forma {
        anchors.fill: parent
        inclinacion: accion.inclinacion
        radius: accion.inclinacion === 0 ? 5 : Tema.radioChico
        transform: Translate { x: accion.hundido - (accion.dura && toque.containsMouse && !toque.pressed ? 1 : 0); y: accion.hundido - (accion.dura && toque.containsMouse && !toque.pressed ? 1 : 0) }
        border.width: accion.dura ? 1.5 : 0
        border.color: accion.tono
        color: accion.dura ? (accion.fuerte ? accion.tono : accion.tinta.fondo)
             : accion.sobreColor ? (accion.fuerte ? Tema.alfa(accion.tinta.fondoAlto, toque.pressed ? 1 : toque.containsMouse ? 0.92 : 0.82)
                                                  : Tema.alfa("#000000", toque.pressed ? 0.3 : toque.containsMouse ? 0.22 : 0.14))
             : accion.fuerte ? Tema.alfa(accion.tono, toque.pressed ? 0.42 : toque.containsMouse ? 0.32 : 0.22)
                             : Tema.alfa(Tema.texto, toque.pressed ? 0.16 : toque.containsMouse ? 0.11 : 0.06)
        Behavior on color { ColorAnimation { duration: Movimiento.ms(120) } }
    }
    Row {
        id: fila
        anchors.centerIn: parent
        transform: Translate { x: accion.hundido; y: accion.hundido }
        spacing: 6
        Icono {
            visible: accion.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: accion.icono
            tam: "chico"
            tono: accion.dura ? (accion.fuerte ? accion.tinta.fondoAlto : accion.tono)
                : accion.sobreColor ? (accion.fuerte ? Tema.texto : accion.tinta.fondoAlto)
                : accion.fuerte ? Qt.lighter(accion.tono, 1.25) : accion.tinta.textoSuave
        }
        Texto {
            visible: accion.texto !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: accion.texto
            tipo: "boton"
            font.pixelSize: accion.letra
            font.weight: accion.dura ? Font.Bold : Font.Medium
            tono: accion.dura ? (accion.fuerte ? accion.tinta.fondoAlto : Tema.texto)
                : accion.sobreColor ? (accion.fuerte ? Tema.texto : accion.tinta.fondoAlto)
                : accion.fuerte ? Qt.lighter(accion.tono, 1.3) : Tema.texto
        }
    }
    Suena { target: toque; tipo: "button" }
    MouseArea {
        id: toque
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: accion.pulsado()
    }
    Enfoque {}
}
