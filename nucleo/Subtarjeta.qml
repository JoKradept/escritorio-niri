import QtQuick
import qs.nucleo

// Renglon que sale debajo de una TarjetaImagen, como las dificultades de osu! (PanelBeatmap):
// orilla del tono con un punto, letra de rango, nombre, detalle y una pildora con estrellitas.
PanelCarrusel {
    id: sub

    property string texto: ""
    property string detalle: ""             // en chico junto al texto ("mapeado por ...")
    property string rango: ""               // letra en su pildora ("" = sin ella)
    property string icono: ""               // en la pildora de abajo
    property string cifra: ""               // pildora de abajo ("" = sin ella)
    property real parte: 0                  // 0..1: cuantas estrellitas se prenden
    property color tono: Tema.morado
    property bool elegida: false
    readonly property color tonoLetra: tono.hslLightness < 0.52 ? "#ffd966" : Qt.rgba(0, 0, 0, 0.75)
    readonly property real margen: rango !== "" ? 57 : 21

    activa: elegida
    pestana: 13
    lomo: tono
    orilla: tono
    brillo: tono
    tinte: Tema.alfa(tono, 0.25)
    semilla: texto
    triCuantos: 2
    triEscala: 1.2
    triGrosor: 0.01
    triVelocidad: 0.3
    triVertical: true
    triTono: Tema.alfa(tono, 0.25)

    Rectangle {
        x: 2.5
        anchors.verticalCenter: parent.verticalCenter
        width: 9
        height: 9
        radius: 4.5
        color: "transparent"
        border.width: 0.8
        border.color: sub.tonoLetra
        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: sub.tonoLetra }
    }
    Rectangle {
        id: letra
        visible: sub.rango !== ""
        x: 21
        anchors.verticalCenter: parent.verticalCenter
        width: 31
        height: 16
        radius: 8
        color: Tema.rangos[sub.rango] ?? Tema.superficie2
        Text { anchors.centerIn: parent; text: sub.rango === "X" ? "SS" : sub.rango; font.family: Tema.fuenteRango; font.pixelSize: 11; color: Qt.darker(letra.color, 3.4) }
    }
    LetraSombra {
        id: nombre
        x: sub.margen
        y: sub.cifra !== "" ? 11.8 - height / 2 : (sub.height - height) / 2
        width: Math.min(implicitWidth, sub.width * 0.6)
        text: sub.texto
        osu: 16
        peso: Font.Bold
        font.letterSpacing: -0.4
    }
    LetraSombra { x: nombre.x + nombre.width + 3; anchors.baseline: nombre.baseline; text: sub.detalle; osu: 14; peso: Font.Bold; font.letterSpacing: -0.5; tono: Tema.contenido }
    Insignia { id: ins; visible: sub.cifra !== ""; x: sub.margen; y: 23.8; recta: true; height: 13.9; texto: sub.cifra; icono: sub.icono; tono: sub.tono; tonoTexto: sub.tonoLetra }
    Row {
        visible: ins.visible
        x: ins.x + ins.width + 3
        anchors.verticalCenter: ins.verticalCenter
        spacing: 1.6
        Repeater {
            model: 10
            Text {
                required property int index
                readonly property real llena: 0.4 + 0.6 * Math.max(0, Math.min(1, sub.parte * 10 - index))
                width: 8
                height: 8
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "󰓎"
                font.family: Tema.fuenteIconos
                font.pixelSize: 13
                scale: llena
                color: sub.tono
                opacity: llena
            }
        }
    }
}
