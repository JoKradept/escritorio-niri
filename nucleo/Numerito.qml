import QtQuick
import qs.nucleo

// El numerito rojo de un boton de la barra (CountCircle de ToolbarNotificationButton.cs). Al subir la
// cuenta brinca y destella.
Rectangle {
    id: numerito
    property int cuenta: 0
    property int previa: 0
    opacity: cuenta > 0 ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
    x: parent.width * 0.7 - width / 2
    y: parent.height * 0.25 - height / 2
    width: cifra.implicitWidth + 10
    height: 16
    radius: 8
    color: "#ff0000"
    onCuentaChanged: {
        if (cuenta > previa) brinco.restart();
        if (cuenta > 0) cifra.text = cuenta > 99 ? "99+" : cuenta;      // al irse se desvanece con la ultima
        previa = cuenta;
    }
    ParallelAnimation {
        id: brinco
        NumberAnimation { target: numerito; property: "scale"; from: 1.1; to: 1; duration: Movimiento.ms(600); easing.type: Easing.OutElastic }
        ColorAnimation { target: numerito; property: "color"; from: "#ffffff"; to: "#ff0000"; duration: Movimiento.ms(600); easing.type: Easing.OutQuint }
    }
    Letra {
        id: cifra
        anchors.centerIn: parent
        osu: 14
        peso: Font.Black
        tono: "#ffffff"
    }
}
