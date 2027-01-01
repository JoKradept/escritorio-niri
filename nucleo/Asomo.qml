import QtQuick
import qs.nucleo

// El ↺ de los ajustes de osu! (SettingsRevertToDefaultButton): asoma por detras del borde derecho de su padre.
// Poner como hijo directo del elemento del que sale (queda detras con z: -1).
Item {
    id: asomo
    property bool mostrar: true
    signal pulsado

    property real sale: mostrar ? 1 : 0
    Behavior on sale {
        NumberAnimation {
            duration: Movimiento.ms(asomo.mostrar ? 200 : 120)
            easing.type: asomo.mostrar ? Easing.OutElastic : Easing.OutExpo
            easing.period: 1.2
        }
    }
    x: parent.width - 28 + 18 * sale
    width: 28
    height: parent.height
    z: -1
    visible: sale > 0.01

    Rectangle {
        anchors.fill: parent
        radius: 5
        color: area.containsMouse ? Tema.panel.superficie2 : Tema.panel.superficie
        Behavior on color { ColorAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
    }
    Icono {
        x: 10 + (18 - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        text: "\uf0e2"        // flecha en sentido contrario al reloj (deshacer)
        font.pixelSize: 15
        tono: area.containsMouse ? Tema.panel.contenido : Tema.panel.textoSuave
    }
    Suena { target: area }
    MouseArea {
        id: area
        x: 10
        width: 18
        height: parent.height
        enabled: asomo.mostrar
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: asomo.pulsado()
    }
    Globo { visible: area.containsMouse; texto: "Restablecer" }
}
