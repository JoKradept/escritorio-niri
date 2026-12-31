import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.nucleo

// Un trazo sobre la captura (ver Captura.trazos). `base` es la imagen de abajo, para pixelar y difuminar.
Item {
    id: trazo
    property var cap
    property var a: ({})
    property Item base: null
    property bool escribiendo: false
    readonly property alias campo: carga.item       // con texto: el TextEdit
    readonly property rect caja: cap.caja(a)
    readonly property bool tapa: a.t === "pixelar" || a.t === "difuminar"
    readonly property real borde: tapa || a.t === "texto" ? 0 : (a.g ?? 0) * 3 + 10
    x: caja.x - borde
    y: caja.y - borde
    width: caja.width + 2 * borde
    height: caja.height + 2 * borde
    readonly property bool conSombra: a.s === true && !escribiendo

    // El marcatextos se aplana antes de hacerse transparente: si no, se oscurece donde se cruza.
    opacity: a.t === "marcatextos" ? 0.42 : 1
    layer.enabled: a.t === "marcatextos" || conSombra
    layer.effect: conSombra ? sombra : null
    Component {
        id: sombra
        MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.6; shadowBlur: 0.35; shadowHorizontalOffset: 1; shadowVerticalOffset: 2 }
    }

    Loader {
        id: carga
        anchors.fill: parent
        sourceComponent: ({ rectangulo: cRect, elipse: cElipse, pixelar: cPixel, difuminar: cBlur, texto: cTexto, numero: cNumero })[trazo.a.t] ?? cLinea
    }
    Component {
        id: cLinea
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: trazo.a.c ?? "red"
                strokeWidth: trazo.a.g ?? 1
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathMultiline {
                    paths: {
                        const o = trazo.a.p ?? [], l = o.map(q => Qt.point(q.x - trazo.x, q.y - trazo.y));
                        if (l.length < 2) return [];
                        if (trazo.a.t !== "flecha") return [l];
                        const f = l[l.length - 1], i = l[0], ang = Math.atan2(f.y - i.y, f.x - i.x), r = Math.min(8 + trazo.a.g * 2.6, Math.max(8, Math.hypot(f.x - i.x, f.y - i.y)));
                        const ala = d => Qt.point(f.x - r * Math.cos(ang + d), f.y - r * Math.sin(ang + d));
                        return [l, [ala(0.55), f, ala(-0.55)]];
                    }
                }
            }
        }
    }
    Component {
        id: cRect
        Item {
            Rectangle { anchors.fill: parent; anchors.margins: trazo.borde - (trazo.a.g ?? 0) / 2; radius: 2; color: trazo.a.r || "transparent"; border.width: trazo.a.g ?? 0; border.color: trazo.a.c ?? "red" }
        }
    }
    Component {
        id: cElipse
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: trazo.a.g > 0 ? trazo.a.c : "transparent"
                strokeWidth: trazo.a.g ?? 1
                fillColor: trazo.a.r || "transparent"
                PathAngleArc { centerX: trazo.width / 2; centerY: trazo.height / 2; radiusX: trazo.caja.width / 2; radiusY: trazo.caja.height / 2; startAngle: 0; sweepAngle: 360 }
            }
        }
    }
    component Pedazo: ShaderEffectSource {
        property real cada: 1
        sourceItem: trazo.base
        sourceRect: trazo.base ? Qt.rect(trazo.caja.x - trazo.base.x, trazo.caja.y - trazo.base.y, trazo.caja.width, trazo.caja.height) : Qt.rect(0, 0, 0, 0)
        textureSize: Qt.size(Math.max(1, Math.round(trazo.caja.width / cada)), Math.max(1, Math.round(trazo.caja.height / cada)))
    }
    // Dos pasos: el primero guarda copias cada vez mas chicas, para que cada cuadro sea el promedio y no un punto suelto.
    Component {
        id: cPixel
        Item {
            Pedazo { id: entera; anchors.fill: parent; mipmap: true; smooth: true; visible: false }
            ShaderEffectSource {
                readonly property real cada: Math.max(2, trazo.a.f ?? 12)
                anchors.fill: parent
                sourceItem: entera
                smooth: false
                textureSize: Qt.size(Math.max(1, Math.round(width / cada)), Math.max(1, Math.round(height / cada)))
            }
        }
    }
    Component {
        id: cBlur
        Item {
            clip: true
            Pedazo { id: turbia; anchors.fill: parent; cada: 4; visible: false }
            MultiEffect { anchors.fill: parent; source: turbia; autoPaddingEnabled: false; blurEnabled: true; blur: 1; blurMax: 64; blurMultiplier: Math.max(0.05, (trazo.a.f ?? 20) / 40) }
        }
    }
    Component {
        id: cTexto
        TextEdit {
            text: trazo.a.txt ?? ""
            readOnly: !trazo.escribiendo
            selectByMouse: trazo.escribiendo
            activeFocusOnPress: trazo.escribiendo
            color: trazo.a.cl ?? "red"
            selectionColor: Tema.acento
            font.family: Tema.fuente
            font.weight: Font.Bold
            font.pixelSize: trazo.a.l ?? 20
            cursorDelegate: Rectangle { width: 2; color: Tema.acento; visible: trazo.escribiendo }
        }
    }
    Component {
        id: cNumero
        Item {
            Rectangle {
                anchors.centerIn: parent
                width: trazo.caja.width; height: trazo.caja.height; radius: width / 2
                color: trazo.a.r || "transparent"
                Text { anchors.centerIn: parent; text: trazo.a.n ?? ""; color: trazo.a.cl ?? "white"; font.family: Tema.fuente; font.weight: Font.Bold; font.pixelSize: trazo.a.l ?? 20 }
            }
        }
    }
}
