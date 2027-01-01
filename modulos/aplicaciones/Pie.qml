import QtQuick
import qs.nucleo

// Pie del juego: Atras, los tres botones y la galleta, que abre la aplicacion elegida.
Item {
    id: pie
    property var v
    property var datos
    property var cerrar
    property bool opciones: false
    readonly property var diseno: datos.disenoDe(v.app)
    onOpcionesChanged: if (!opciones) datos.notaDiseno = ""
    height: 50

    transform: Translate { y: entra.corrida }
    Llegada { id: entra; distancia: 50; dura: 500 }
    Component.onCompleted: entra.entrar(0)

    Rectangle { anchors.fill: parent; color: Tema.fondo }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    BotonVolver { x: 19.5; y: -11.5; activeFocusOnTab: false; onPulsado: pie.cerrar() }
    Row {
        x: 304
        y: -15
        spacing: 7
        BotonPie { texto: "Favoritas"; icono: "󰋑"; tono: "#b2ff66"; activeFocusOnTab: false; activo: pie.v.coleccion === "favoritas"; onPulsado: { pie.v.coleccion = activo ? "" : "favoritas"; pie.v.enfocar(); } }
        BotonPie { texto: "Apagar"; icono: "󰐥"; tono: "#66ccff"; activeFocusOnTab: false; onPulsado: Paneles.abrir("apagar") }
        BotonPie { texto: "Opciones"; icono: "󰒓"; tono: "#8c66ff"; activeFocusOnTab: false; activo: pie.opciones; onPulsado: pie.opciones = !pie.opciones }
    }

    // Ventanita de Opciones: sale de su boton, hacia arriba.
    Item {
        id: caja
        x: 556
        width: 230
        height: lista.height + 20
        y: -26 - height
        scale: 0.7 + 0.3 * sale.valor
        transformOrigin: Item.Bottom
        opacity: pie.opciones && pie.v.app ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutQuint } }
        visible: opacity > 0.01
        Resorte { id: sale; meta: pie.opciones && pie.v.app ? 1 : 0; rebote: meta > 0 ? 0.6 : 0; dura: 500 }
        Rectangle { anchors.fill: parent; radius: 10; color: Tema.fondo; border.width: 2; border.color: "#8c66ff" }
        MouseArea { anchors.fill: parent }
        Column {
            id: lista
            x: 10
            y: 10
            width: parent.width - 20
            spacing: 6
            Letra { text: pie.v.app?.nombre ?? ""; width: parent.width; osu: 18; peso: Font.Bold }
            component Fila: Item {
                id: fila
                property string icono
                property string texto
                property color tono: Tema.texto
                signal pulsada
                width: parent.width
                height: 32
                Rectangle { anchors.fill: parent; radius: 6; color: zona.containsMouse ? Tema.superficie2 : Tema.superficie; Behavior on color { Tinte {} } }
                Row {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9
                    Icono { anchors.verticalCenter: parent.verticalCenter; text: fila.icono; tono: fila.tono }
                    Letra { anchors.verticalCenter: parent.verticalCenter; text: fila.texto; osu: 16; peso: Font.DemiBold; tono: fila.tono }
                }
                MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { pie.opciones = false; fila.pulsada(); pie.v.enfocar(); } }
            }
            Fila { icono: "󰋑"; texto: pie.v.app?.favorita ? "Quitar de favoritas" : "Agregar a favoritas"; onPulsada: pie.datos.alternarFavorita(pie.v.app) }
            Fila { icono: pie.v.app?.privada ? "󰈈" : "󰈉"; texto: pie.v.app?.privada ? "Mostrar al compartir" : "Ocultar al compartir"; onPulsada: pie.datos.alternarPrivada(pie.v.app) }
            Fila { visible: pie.v.app !== null && pie.datos.ventanas(pie.v.app).length > 0; icono: "󰅖"; texto: "Cerrar sus ventanas"; onPulsada: pie.datos.ventanas(pie.v.app).forEach(x => x.close()) }
            Fila { visible: pie.datos.conDisenos; icono: "󰸉"; texto: (pie.diseno?.fondos?.length ?? 0) > 0 ? "Cambiar fondos (" + pie.diseno.fondos.length + ")" : "Ponerle fondos"; onPulsada: pie.datos.pedirDiseno(pie.v.app, "fondos") }
            Fila { visible: pie.datos.conDisenos; icono: "󰝚"; texto: pie.diseno?.cancion ? "Cambiar canción" : "Ponerle canción"; onPulsada: pie.datos.pedirDiseno(pie.v.app, "cancion") }
            Fila { visible: pie.diseno !== null; icono: "󰅖"; texto: "Quitar su diseño"; onPulsada: pie.datos.ponerDiseno(pie.v.app.id, null) }
            Letra { visible: text !== ""; width: parent.width; text: pie.datos.notaDiseno; osu: 14; tono: Tema.peligro; wrapMode: Text.Wrap }
            Fila { icono: "󰦛"; texto: "Olvidar cuánto la uso"; tono: Tema.peligro; onPulsada: pie.datos.olvidar(pie.v.app) }
        }
    }

    Logo {
        lado: 187
        visible: !Paneles.galletaFuera
        x: parent.width - 76.5 - lado / 2
        y: 14 - lado / 2
        onPulsado: pie.v.abrir()
    }
}
