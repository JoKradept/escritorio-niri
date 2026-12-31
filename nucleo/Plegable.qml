import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Titulo que pliega y despliega sus controles, como "Dispositivo: Tableta" en osu!: pastilla llena,
// abierto; pastilla hueca y texto morado, plegado. Hace lo mismo que el ☰ de Grupo; no prende ni apaga nada.
//   Plegable { titulo: "Pantalla: DP-1"; ...controles... }
ColumnLayout {
    id: plegable

    property string titulo: ""
    property bool abierto: true
    property color tono: Tema.girar("#7f5de8")
    default property alias contenido: cuerpo.data

    // Para el buscador de Lateral: aparece si coincide su titulo o cualquiera de sus controles.
    readonly property string etiqueta: titulo + " " + Array.from(cuerpo.children).map(c => c.etiqueta ?? "").join(" ")

    Layout.fillWidth: true
    spacing: 0

    // El clic vale en la pastilla y el texto, no en todo el renglon.
    Item {
        id: cabeza
        Layout.topMargin: 6
        implicitWidth: Math.min(letrero.implicitWidth + 24, plegable.width)
        implicitHeight: 34

        Rectangle {
            id: pastilla
            readonly property color vivo: area.containsMouse ? Tema.girar("#8c66ff") : plegable.tono
            anchors.verticalCenter: parent.verticalCenter
            width: 13
            height: 26
            radius: width / 2
            color: Tema.alfa(vivo, plegable.abierto ? 1 : 0)
            border.width: 3
            border.color: plegable.abierto || area.containsMouse ? vivo : Qt.darker(plegable.tono, 1.3)
            Behavior on color { Tinte {} }
            Behavior on border.color { Tinte {} }
            Apriete { id: brinca; objetivo: pastilla; presionado: area.pressed; minimo: 0.8 }
        }
        Texto {
            id: letrero
            x: 24
            width: parent.width - x
            anchors.verticalCenter: parent.verticalCenter
            text: plegable.titulo
            tipo: "opcion"
            font.weight: Font.Bold
            tono: plegable.abierto ? "#ffffff" : area.containsMouse ? Tema.girar("#d6cff0") : Tema.girar("#c2b8e0")
            Behavior on tono { Tinte {} }
        }
        Suena { target: area; clic: false }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { plegable.abierto = !plegable.abierto; Sonidos.toca(plegable.abierto ? "dropdown-open" : "dropdown-close"); }
        }
    }
    onAbiertoChanged: brinca.brincar()

    // Los controles se pliegan. Solo se recorta mientras se mueve: abiertos, lo que sale de sus
    // orillas (inclinacion, el boton que se asoma) debe verse.
    Item {
        Layout.fillWidth: true
        implicitHeight: (cuerpo.implicitHeight + 10) * Math.max(0, abre.valor)
        visible: abre.valor > 0.004
        enabled: plegable.abierto
        Resorte { id: abre; meta: plegable.abierto ? 1 : 0; respuesta: 0.3; freno: 1 }
        Item {
            x: -20
            width: parent.width + 60
            height: parent.height
            clip: abre.valor < 0.999
            opacity: Math.min(1, abre.valor * 1.3)
            ColumnLayout {
                id: cuerpo
                x: 20
                y: 10
                width: parent.width - 60
                spacing: 10
            }
        }
    }
}
