import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Muestras de animacion: la misma Opcion con animaciones distintas, prendiendose y
// apagandose solas, para elegir cual se parece mas a osu!.
//   qs -c escritorio ipc call animaciones alternar   (o el boton "Animaciones" de la paleta)
Lanzador {
    id: lanzador
    nombre: "animaciones"
    tarda: Movimiento.ms(500)

    panel: Component {
        Panel {
            id: panel
            pantalla: lanzador.pantalla
            titulo: "Muestras de animación"
            descripcion: "Se prenden y apagan solas (movimiento exagerado a 40 px). Dime la letra que más se parezca a osu! (también puedes hacer clic en cada una)."
            icono: "󰐊"
            tono: Tema.azul
            ancho: 900

            onCerrar: lanzador.cerrar()

            property bool prendidas: false
            Timer {
                interval: 2500
                running: true
                repeat: true
                onTriggered: panel.prendidas = !panel.prendidas
            }

            accesorios: Chip { relleno: true; tono: panel.prendidas ? Tema.exito : Tema.superficie2; texto: panel.prendidas ? "prendidas" : "apagadas" }

            Seccion {
                Layout.fillWidth: true
                Layout.leftMargin: sobra
                Layout.rightMargin: sobra
                titulo: "Opción elegida"
                icono: "󰆽"
                tono: Tema.rojo

                Repeater {
                    model: [
                        { l: "A", t: "OutQuint 400 · color 300", d: "La actual", m: 400, c: Easing.OutQuint, cd: 300, cc: Easing.OutQuint },
                        { l: "B", t: "OutCubic 220 · color 140", d: "La de antes (rápida)", m: 220, c: Easing.OutCubic, cd: 140, cc: Easing.Linear },
                        { l: "C", t: "OutBack 450", d: "Se pasa un poco y regresa", m: 450, c: Easing.OutBack, cd: 300, cc: Easing.OutQuint },
                        { l: "D", t: "OutElastic 900", d: "Rebota como resorte", m: 900, c: Easing.OutElastic, cd: 300, cc: Easing.OutQuint },
                        { l: "E", t: "InOutCubic 350", d: "Suave al empezar y al terminar", m: 350, c: Easing.InOutCubic, cd: 350, cc: Easing.InOutCubic },
                        { l: "F", t: "Movimiento 150 · color 600", d: "Se mueve rápido, el color se funde lento", m: 150, c: Easing.OutCubic, cd: 600, cc: Easing.OutCubic },
                        { l: "G", t: "OutExpo 700 · color 500", d: "Arranca de golpe, frena muy largo", m: 700, c: Easing.OutExpo, cd: 500, cc: Easing.OutExpo },
                        { l: "H", t: "Sin movimiento · color 400", d: "Solo fundido de color", m: 0, c: Easing.Linear, cd: 400, cc: Easing.OutQuad },
                        { l: "I", t: "InOutQuart 450", d: "Lento, rápido en medio, lento", m: 450, c: Easing.InOutQuart, cd: 450, cc: Easing.InOutQuart },
                        { l: "J", t: "InOutQuint 500", d: "Más marcado que la I", m: 500, c: Easing.InOutQuint, cd: 500, cc: Easing.InOutQuint },
                        { l: "K", t: "InOutExpo 600", d: "El más extremo: casi salta en medio", m: 600, c: Easing.InOutExpo, cd: 600, cc: Easing.InOutExpo },
                        { l: "L", t: "InOutCirc 500", d: "Arranque y frenado redondos", m: 500, c: Easing.InOutCirc, cd: 500, cc: Easing.InOutCirc },
                        { l: "M", t: "Tres tiempos · salto 25 %", d: "Lento, salto, lento (salto normal)", m: 500, c: Easing.BezierSpline, s: 0.25, cd: 300, cc: Easing.OutQuint },
                        { l: "N", t: "Tres tiempos · salto 12 %", d: "Salto rápido", m: 500, c: Easing.BezierSpline, s: 0.12, cd: 300, cc: Easing.OutQuint },
                        { l: "O", t: "Tres tiempos · salto 7 % · curvos", d: "Arranque y llegada con curva", m: 500, c: Easing.BezierSpline, s: 0.07, li: false, fa: false, cd: 300, cc: Easing.OutQuint },
                        { l: "P", t: "Tres tiempos · salto 7 % · lineales", d: "Arranque y llegada a velocidad constante", m: 500, c: Easing.BezierSpline, s: 0.07, li: true, fa: false, cd: 300, cc: Easing.OutQuint },
                        { l: "Q", t: "Tres tiempos · frena antes del salto", d: "Sale rápido, frena, salto, llegada lineal ", m: 500, c: Easing.BezierSpline, s: 0.07, li: true, fa: true, cd: 300, cc: Easing.OutQuint },
                        { l: "R", t: "Natural · curva continua", d: "La de antes", nat: true, m: 220, c: Easing.Linear, cd: 300, cc: Easing.OutQuint },
                        { l: "S", t: "Resorte", d: "La nueva (predeterminada)", res: true, nat: true, m: 220, c: Easing.Linear, cd: 200, cc: Easing.OutCubic }
                    ]
                    Opcion {
                        id: muestra
                        required property var modelData
                        property bool propia: false
                        property bool tocada: false
                        icono: "󰚌"
                        codigo: modelData.l
                        texto: modelData.l + " · " + modelData.t
                        detalle: modelData.d
                        tono: Tema.rojo
                        desplazamiento: 40      // exagerado para que se note la animacion
                        elegida: tocada ? propia : panel.prendidas
                        duracionMovimiento: modelData.m
                        curvaMovimiento: modelData.c
                        salto: modelData.s ?? 0.12
                        tramosLineales: modelData.li ?? true
                        frenarAntes: modelData.fa ?? false
                        natural: modelData.nat ?? false
                        resorte: modelData.res ?? false
                        duracionColor: modelData.cd
                        curvaColor: modelData.cc
                        onPulsada: { propia = !elegida; tocada = true; }
                    }
                }
            }
        }
    }
}
