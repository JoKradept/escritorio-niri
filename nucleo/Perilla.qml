import QtQuick
import QtQuick.Effects
import qs.nucleo

// Perilla de volumen (VolumeMeter de osu!): circulo oscuro, arco con el valor (de abajo, por la izquierda, hasta
// la derecha: 270 grados) que brilla de su tono, numero delgado al centro y la etiqueta en una pildora al lado.
// Con el raton encima (o `activa`) crece un poco y brilla alrededor. Se arrastra en vertical: 200 px es todo.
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
    property real tamano: 100
    property color tono: Tema.rosa
    property bool anillo: false
    property bool activa: false         // forzar el estado resaltado
    property bool apagada: false        // silenciada: solo cambia el dibujo de la bocina, como en osu!
    property real paso: 0.05            // lo que sube o baja cada muesca de la rueda
    property real tope: 1               // hasta donde sube la rueda
    property real anchoEtiqueta: 220       // lo mas que puede medir la pildora; se ajusta al texto
    readonly property real anchoPildora: Math.min(anchoEtiqueta, letra.implicitWidth + 64)
    signal movido(real valor)
    signal pulsada

    readonly property bool resaltada: activa || area.containsMouse || bocina.encima
    property color colorArco: anillo ? (apagada ? "#8a979d" : tono)
        : "#ffffff"
    Behavior on colorArco { Tinte {} }

    implicitWidth: tamano + (etiqueta !== "" ? 10 + anchoPildora : 0)
    implicitHeight: tamano
    transformOrigin: Item.TopLeft
    scale: resaltada && !anillo ? 1.04 : 1
    Behavior on scale { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutExpo } }

    // Brillo alrededor cuando esta resaltada
    Sombra {
        anchors.fill: circulo
        radio: width / 2
        difuso: 10
        tono: Tema.alfa(perilla.tono, 0.1)
        opacity: perilla.resaltada ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutExpo } }
    }

    Rectangle {
        id: circulo
        width: perilla.tamano
        height: width
        radius: width / 2
        color: perilla.anillo ? "#1b1e20" : "#111111"
        // El brillo de osu! tambien tine el circulo por dentro.
        Rectangle { anchors.fill: parent; radius: width / 2; color: Tema.alfa(perilla.tono, 0.1); opacity: perilla.resaltada && !perilla.anillo ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutExpo } } }

        // Debajo del icono: el doble clic ahi es silenciar dos veces, no restablecer.
        MouseArea {
            property real antes: 0
            anchors.fill: parent
            preventStealing: true
            onPressed: e => antes = e.y
            onPositionChanged: e => {
                const d = (antes - e.y) / 200;
                if (!pressed || perilla.soloVer || Math.abs(d) < 0.01) return;
                antes = e.y;
                perilla.movido(Math.max(0, Math.min(Math.max(perilla.tope, perilla.valor), perilla.valor + d)));
            }
            onDoubleClicked: {
                if (isNaN(perilla.predeterminado)) return;
                perilla.movido(perilla.predeterminado);
                brinco.brincar();
            }
        }
        Apriete { id: brinco; objetivo: circulo }

        // Arco del valor (sin riel, como osu!), con brillo: suave en reposo, del tono y mas fuerte con el raton encima.
        ShaderEffect {
            x: -margen
            y: -margen
            width: lado + 2 * margen
            height: width
            fragmentShader: Qt.resolvedUrl("sombras/arco.frag.qsb")
            readonly property real lado: perilla.tamano
            readonly property real margen: 12
            readonly property real radio: lado * (perilla.anillo ? 0.42 : 0.3825)
            readonly property real grosor: perilla.anillo ? lado * 0.08 : Math.max(1.5, lado * 0.015)
            readonly property real inicio: (perilla.anillo ? -90 : 90) * Math.PI / 180
            readonly property real giro: (perilla.anillo ? 2 : 1.5) * Math.PI * Math.max(0.001, Math.min(1, sigue.valor))
            readonly property real redondo: perilla.anillo ? 1 : 0
            readonly property real difuso: 19.2
            readonly property color tono: perilla.anillo && sigue.valor < 0.005 ? "transparent" : perilla.colorArco
            readonly property color riel: perilla.anillo ? "#394246" : "transparent"
            readonly property color brillo: perilla.anillo ? "transparent" : perilla.tono
        }

        Resorte { id: sigue; meta: perilla.valor; freno: 1; respuesta: 0.24 }
        // En osu! el numero cuenta junto con el arco, y al tope dice MAX y brilla.
        Text {
            anchors.centerIn: parent
            readonly property int ciento: Math.round(sigue.valor * 100)
            readonly property bool tope: ciento === Math.round(perilla.tope * 100) && !perilla.soloVer
            anchors.verticalCenterOffset: perilla.tamano * (perilla.anillo ? 0.09 : -0.02)
            text: tope ? "MAX" : perilla.anillo ? ciento + " %" : ciento
            font.family: perilla.anillo ? Tema.fuente : Tema.fuenteRango
            font.weight: perilla.anillo ? Font.Bold : Font.Normal
            font.pixelSize: perilla.tamano * (perilla.anillo ? 0.2 : 0.17)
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
        x: perilla.tamano + 10
        anchors.verticalCenter: circulo.verticalCenter
        width: perilla.anchoPildora
        height: 20
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: "#111111"
        }
        Letra {
            id: letra
            anchors.centerIn: parent
            width: Math.min(implicitWidth, perilla.anchoEtiqueta - 22)
            text: perilla.etiqueta.toUpperCase()
            osu: 16
            peso: Font.Black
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
