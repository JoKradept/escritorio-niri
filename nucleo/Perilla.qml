import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import qs.nucleo

// Perilla de volumen como el aviso de volumen de osu!: circulo oscuro translucido, arco con
// el valor (de abajo, por la izquierda, hasta la derecha: 270 grados), numero delgado al centro y la etiqueta
// en una pildora oscura al lado. Con el raton encima (o `activa`) el circulo se tine del tono,
// brilla alrededor y el arco toma el tono.
// `anillo`: el aviso al cambiar volumen o brillo; anillo grueso y completo con riel, icono sobre el numero.
// Rueda: +-5 %. Doble clic en el circulo: regresa al `predeterminado` (si tiene). Clic en el icono: `pulsada` (p. ej. silenciar).
Item {
    id: perilla

    property real valor: 0              // 0..1
    property real predeterminado: NaN   // NaN: sin predeterminado
    property string etiqueta: ""
    property string icono: ""
    property bool iconoPulsable: true   // false: el icono solo es un dibujo
    property bool soloVer: false        // muestra el valor, pero no se puede cambiar
    property bool iconoFijo: true       // false: el icono solo sale al pasar el raton
    property string iconoApagada: "󰝟"
    property real tamano: 110
    property color tono: Tema.rosa
    property bool anillo: false
    property bool activa: false         // forzar el estado resaltado
    property bool apagada: false        // silenciada: solo cambia el dibujo de la bocina, como en osu!
    property real paso: 0.05            // lo que sube o baja cada muesca de la rueda
    property real tope: 1               // hasta donde sube la rueda
    property real anchoEtiqueta: 220       // lo mas que puede medir la pildora; se ajusta al texto
    readonly property real anchoPildora: Math.min(anchoEtiqueta, letra.implicitWidth + 70)
    signal movido(real valor)
    signal pulsada

    readonly property bool resaltada: activa || area.containsMouse || bocina.encima
    property color colorArco: anillo ? (apagada ? Tema.gris("#8a979d") : tono)
        : resaltada ? Qt.tint("#ffffff", Tema.alfa(tono, 0.2)) : Qt.rgba(0.85, 0.85, 0.87, 0.9)
    Behavior on colorArco { Tinte {} }

    implicitWidth: tamano + (etiqueta !== "" ? 12 + anchoPildora : 0)
    implicitHeight: tamano

    // Brillo alrededor cuando esta resaltada
    Rectangle {
        anchors.fill: circulo
        radius: width / 2
        color: "transparent"
        border.width: Math.max(6, perilla.tamano * 0.06)
        border.color: perilla.tono
        opacity: perilla.resaltada ? 0.6 : 0
        Behavior on opacity { Fundido {} }
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 32 }
    }

    Rectangle {
        id: circulo
        width: perilla.tamano
        height: width
        radius: width / 2
        color: perilla.anillo ? Tema.gris("#1b1e20") : perilla.resaltada ? Qt.tint("#111111", Tema.alfa(perilla.tono, 0.14)) : "#111111"
        Behavior on color { Tinte {} }

        // Debajo del icono: el doble clic ahi es silenciar dos veces, no restablecer.
        MouseArea {
            anchors.fill: parent
            onDoubleClicked: {
                if (isNaN(perilla.predeterminado)) return;
                perilla.movido(perilla.predeterminado);
                brinco.brincar();
            }
        }
        Apriete { id: brinco; objetivo: circulo }

        // Arco del valor (sin riel, como osu!)
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // Brillo del arco: suave en reposo, del tono y mas fuerte con el raton encima.
            layer.enabled: true
            layer.samples: 4
            layer.effect: MultiEffect {
                shadowEnabled: !perilla.anillo; shadowColor: perilla.resaltada ? perilla.tono : Tema.girar("#cfe6ee"); shadowBlur: 0.6
                shadowHorizontalOffset: 0; shadowVerticalOffset: 0; shadowOpacity: perilla.resaltada ? 1 : 0.45
            }
            ShapePath {     // riel, solo del anillo
                fillColor: "transparent"
                strokeColor: perilla.anillo ? Tema.gris("#394246") : "transparent"
                strokeWidth: perilla.tamano * 0.08
                PathAngleArc {
                    centerX: circulo.width / 2; centerY: circulo.height / 2
                    radiusX: circulo.width * 0.42; radiusY: radiusX
                    startAngle: 0
                    sweepAngle: 360
                }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: perilla.anillo && sigue.valor < 0.005 ? "transparent" : perilla.colorArco
                strokeWidth: perilla.anillo ? perilla.tamano * 0.08 : Math.max(2, perilla.tamano * 0.016)
                capStyle: perilla.anillo ? ShapePath.RoundCap : ShapePath.FlatCap
                PathAngleArc {
                    centerX: circulo.width / 2; centerY: circulo.height / 2
                    radiusX: circulo.width * (perilla.anillo ? 0.42 : 0.3825); radiusY: radiusX
                    startAngle: perilla.anillo ? -90 : 90
                    sweepAngle: (perilla.anillo ? 360 : 270) * Math.max(0.001, Math.min(1, sigue.valor))
                }
            }
        }

        Resorte { id: sigue; meta: perilla.valor; tipo: "seco"; respuesta: 0.28 }
        // En osu! el numero cuenta junto con el arco, y al tope dice MAX y brilla.
        Text {
            anchors.centerIn: parent
            readonly property int ciento: Math.round(sigue.valor * 100)
            readonly property bool tope: ciento === Math.round(perilla.tope * 100) && !perilla.soloVer
            anchors.verticalCenterOffset: perilla.anillo ? perilla.tamano * 0.09 : 0
            text: tope ? "MAX" : perilla.anillo ? ciento + " %" : ciento
            font.family: perilla.anillo ? Tema.fuente : Tema.fuenteRango
            font.weight: perilla.anillo ? Font.Bold : Font.Normal
            font.pixelSize: perilla.tamano * (perilla.anillo ? 0.2 : 0.15)
            color: "#ffffff"
            layer.enabled: tope
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: perilla.tono; shadowBlur: 0.7; shadowHorizontalOffset: 0; shadowVerticalOffset: 0; blurMax: 24 }
        }
        Text {
            visible: perilla.anillo
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.34 - height / 2
            text: perilla.apagada ? perilla.iconoApagada : perilla.icono
            color: perilla.colorArco
            font.family: Tema.fuenteIconos
            font.pixelSize: perilla.tamano * 0.19
        }
        BotonRedondo {
            id: bocina
            // En osu! solo la general lo lleva; en las demas sale con el raton, o si estan calladas.
            visible: !perilla.anillo && perilla.icono !== "" && opacity > 0
            opacity: perilla.iconoFijo || perilla.apagada || perilla.resaltada ? 1 : 0
            Behavior on opacity { Fundido {} }
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.73 - height / 2
            tamano: perilla.tamano * 0.215
            icono: perilla.apagada ? perilla.iconoApagada : perilla.icono
            enabled: perilla.iconoPulsable && !perilla.soloVer
            onPulsado: perilla.pulsada()
        }
    }

    // Etiqueta en pildora oscura
    Item {
        visible: perilla.etiqueta !== ""
        x: perilla.tamano + 12
        anchors.verticalCenter: circulo.verticalCenter
        width: perilla.anchoPildora
        height: 23
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: "#111111"
        }
        Texto {
            id: letra
            anchors.centerIn: parent
            width: Math.min(implicitWidth, perilla.anchoEtiqueta - 22)
            text: perilla.etiqueta.toUpperCase()
            tipo: "control"
            font.weight: Font.Black
            tono: "#ffffff"
        }
    }

    MouseArea {
        id: area
        anchors.fill: circulo
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onWheel: r => {
            if (perilla.soloVer) return;
            const d = r.angleDelta.y > 0 ? perilla.paso : -perilla.paso;
            // Si ya venia amplificado (mas de 100 %), la rueda no lo baja de golpe a 100.
            perilla.movido(Math.max(0, Math.min(Math.max(perilla.tope, perilla.valor), perilla.valor + d)));
        }
    }
    Connections { target: perilla; function onMovido(v) { Sonidos.mueve(v); } }
}
