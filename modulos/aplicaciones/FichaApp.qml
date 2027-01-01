import QtQuick
import Quickshell
import qs.nucleo
import "util.js" as Util

// Ficha de la aplicacion elegida (BeatmapTitleWedge) y, abajo, sus detalles o los procesos
// del equipo en vivo, en el lugar de la clasificacion (BeatmapDetailsArea).
Item {
    id: ficha
    property var v
    property var datos
    readonly property var app: v.vista
    readonly property var ventanas: app ? datos.ventanas(app) : []
    readonly property var gasta: app && ventanas.length ? datos.gasta(app) : null
    readonly property real k: Tema.inclinacion
    readonly property real derecha: v.colIzq + 4                // la orilla derecha, en y = 0
    readonly property int usos: app ? datos.usosDe(app, v.accion) : 0
    readonly property real nivel: usos / datos.masUsos
    readonly property color tono: app ? v.tonoAccion(v.accion) : Tema.rosa
    property date ahora: new Date()
    Timer { running: true; repeat: true; interval: 30000; onTriggered: ficha.ahora = new Date() }

    readonly property bool conProcesos: Preferencias.leer("aplicaciones.procesos", true) !== false
    // La de abajo: "detalles", "procesos" o "nada" (escondido). Se recuerda.
    readonly property string pestana: {
        const p = datos.guardado.abajo ?? "procesos";
        return p === "procesos" && !conProcesos ? "detalles" : p;
    }
    // La tarjeta de arriba: "app" (la elegida) o "equipo" (las graficas). Se recuerda.
    readonly property string arribaVe: datos.guardado.arriba ?? "app"
    Monitor { id: elMonitor; activo: !ficha.v.saliendo && (ficha.arribaVe === "equipo" || ficha.pestana === "procesos") }

    // ---- arriba: que es
    Item {
        id: arriba
        width: parent.width
        height: 242.5
        transform: Translate { x: entra1.corrida }
        opacity: entra1.opacidad
        Llegada { id: entra1; distancia: -150; dura: 600 }
        Component.onCompleted: entra1.entrar(0)

        // Inclinada como en el juego: su orilla izquierda queda fuera de la pantalla.
        Cuna { borde: ficha.derecha; y: 20; height: 222.5 }
        MouseArea { width: ficha.derecha - 50; height: parent.height; acceptedButtons: Qt.AllButtons }

        Item {
            width: parent.width
            height: parent.height
            opacity: ficha.arribaVe === "app" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
            Insignia { x: 12; y: 52; height: 15.5; recta: true; mayusculas: true; tono: ficha.app ? Tema[ficha.app.tono] : Tema.lima; texto: ficha.app ? ficha.app.categoria : "—" }
            LetraSombra { x: 12; y: 71; width: ficha.derecha - 60; text: ficha.app ? ficha.app.nombre : "Nada elegido"; osu: 32; peso: Font.Medium }
            LetraSombra { x: 13; y: 104; width: ficha.derecha - 70; text: ficha.app ? ficha.app.detalle || ficha.app.id : ""; osu: 18; peso: Font.Bold; font.letterSpacing: -0.4 }
            Row {
                y: 126
                spacing: 2
                DatoCuna { conFondo: true; margen: 12; icono: "󰼛"; letra: 20; texto: ficha.app ? ficha.app.usos + (ficha.app.usos === 1 ? " vez" : " veces") : "0" }
                DatoCuna {
                    conFondo: true
                    letra: 29
                    pulsable: ficha.app !== null
                    activo: ficha.app?.favorita ?? false
                    icono: activo ? "󰋑" : "󰋕"
                    texto: activo ? "Favorita" : "Agregar"
                    onPulsado: { ficha.datos.alternarFavorita(ficha.app); ficha.v.enfocar(); }
                }
                Item { width: 5; height: 1 }
                DatoCuna { icono: "󰅐"; letra: 27; texto: ficha.app ? Util.hace(ficha.app.ultimo, ficha.ahora.getTime()) : "—" }
                Item { width: 3; height: 1 }
                DatoCuna { icono: "󰖲"; texto: ficha.ventanas.length === 0 ? "cerrada" : ficha.ventanas.length === 1 ? "1 ventana" : ficha.ventanas.length + " ventanas" }
            }

            // Lo que se va a abrir y sus numeros
            Cuna { borde: ficha.derecha; y: 160; height: 82.5 }
            Row {
                x: 12
                y: 165
                height: 20
                spacing: 3
                Insignia { anchors.verticalCenter: parent.verticalCenter; recta: true; height: 19; icono: "󰓎"; texto: "" + ficha.usos; tono: ficha.tono; tonoTexto: ficha.tono.hslLightness < 0.52 ? Tema.amarillo : Tema.textoSobreColor }
                Item { width: 1; height: 1 }
                Letra { anchors.verticalCenter: parent.verticalCenter; text: ficha.app ? ficha.v.nombreAccion(ficha.v.accion) : ""; osu: 16; peso: Font.Bold; tono: ficha.tono.hslLightness < 0.5 ? Qt.lighter(ficha.tono, 1.6) : ficha.tono }
                Letra { anchors.verticalCenter: parent.verticalCenter; text: "con"; osu: 16; peso: Font.Medium; tono: ficha.tono.hslLightness < 0.5 ? Qt.lighter(ficha.tono, 1.6) : ficha.tono }
                Letra { anchors.verticalCenter: parent.verticalCenter; text: ficha.app ? ficha.v.programa(ficha.app) : ""; osu: 16; peso: Font.Bold; tono: "#a6c5d9" }
            }
            Forma { x: -16 - ficha.k * (y + height / 2); y: 190; height: 51; width: ficha.derecha + 14.5; radius: 8.5; color: Tema.alfa(Tema.fondo, 0.8) }
            Row {
                x: 12
                y: 197.5
                spacing: 8
                Estadistica { width: 65; etiqueta: "Ventanas"; texto: "" + ficha.ventanas.length; parte: ficha.ventanas.length / 5; tono: ficha.tono }
                Estadistica { width: 65; etiqueta: "Acciones"; texto: ficha.app ? "" + ficha.app.acciones.length : "0"; parte: (ficha.app?.acciones.length ?? 0) / 6; tono: ficha.tono }
                Estadistica { width: 65; etiqueta: "Procesos"; texto: "" + (ficha.gasta?.procesos ?? 0); parte: (ficha.gasta?.procesos ?? 0) / 30; tono: ficha.tono }
            }
            Row {
                anchors.right: parent.left
                anchors.rightMargin: -(ficha.derecha - 60)
                y: 197.5
                spacing: 8
                Estadistica { etiqueta: "Uso"; texto: Math.round(100 * (ficha.app?.usos ?? 0) / Math.max(1, ficha.datos.totalUsos)) + " %"; parte: (ficha.app?.usos ?? 0) / Math.max(1, ficha.datos.totalUsos); tono: ficha.tono }
                Estadistica { etiqueta: "Memoria"; texto: ficha.gasta ? Util.memoria(ficha.gasta.ram) : "—"; parte: (ficha.gasta?.ram ?? 0) / 4096; tono: ficha.tono }
                Estadistica { etiqueta: "Procesador"; texto: ficha.gasta ? ("" + ficha.gasta.cpu).replace(".", ",") + " %" : "—"; parte: (ficha.gasta?.cpu ?? 0) / 25; tono: ficha.tono }
                Estadistica { etiqueta: "Abierta"; texto: ficha.gasta ? Util.duracion(ficha.gasta.desde) : "—"; parte: (ficha.gasta?.desde ?? 0) / 28800; tono: ficha.tono }
            }
        }
        Loader {
            x: 12
            y: 77
            width: ficha.derecha - ficha.k * 242 - x - 22
            active: ficha.arribaVe === "equipo" || opacity > 0
            opacity: ficha.arribaVe === "equipo" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
            sourceComponent: Equipo { monitor: elMonitor }
        }
        Insignia { visible: ficha.arribaVe === "equipo"; x: 12; y: 52; height: 15.5; recta: true; mayusculas: true; tono: Tema.azul; texto: "Equipo" }
        Pestanas {
            x: ficha.derecha - ficha.k * 65 - 24 - width
            y: 49
            compacta: true
            opciones: [{ valor: "app", texto: "Aplicación" }, { valor: "equipo", texto: "Equipo" }]
            valor: ficha.arribaVe
            activeFocusOnTab: false
            onElegido: p => { ficha.datos.guardar({ arriba: p }); ficha.v.enfocar(); }
        }
    }

    // ---- abajo
    Item {
        id: abajo
        y: 246.5
        width: parent.width
        height: parent.height - y
        transform: Translate { x: entra2.corrida }
        opacity: entra2.opacidad
        Llegada { id: entra2; distancia: -150; dura: 600 }
        Component.onCompleted: entra2.entrar(0)

        Pestanas {
            x: 12
            y: 7.5
            compacta: true
            opciones: [{ valor: "detalles", texto: "Detalles" }].concat(ficha.conProcesos ? [{ valor: "procesos", texto: "Procesos" }] : [], [{ valor: "nada", texto: "Ocultar" }])
            valor: ficha.pestana
            activeFocusOnTab: false
            onElegido: p => { ficha.datos.guardar({ abajo: p }); ficha.v.enfocar(); }
        }
        Row {
            id: controles
            // La orilla derecha sigue la diagonal de la ficha.
            x: ficha.derecha - ficha.k * (abajo.y + 17.5) - 5 - width
            y: 2.5
            spacing: 5
            opacity: ficha.pestana === "procesos" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
            Selector {
                titulo: "Mostrar"
                implicitHeight: 30
                anchoTotal: 188
                escala: ficha.v.u
                opciones: [{ valor: "apps", texto: "Por app" }, { valor: "todos", texto: "Todos" }, { valor: "suyos", texto: "De la elegida" }]
                valor: procesos.ambito
                onElegido: x => { procesos.ambito = x; ficha.v.enfocar(); }
            }
            Selector {
                titulo: "Ordenar"
                implicitHeight: 30
                anchoTotal: 178
                escala: ficha.v.u
                opciones: [{ valor: "cpu", texto: "CPU" }, { valor: "ram", texto: "Memoria" }, { valor: "nombre", texto: "Nombre" }]
                valor: procesos.orden
                onElegido: x => { procesos.orden = x; ficha.v.enfocar(); }
            }
        }

        // -- procesos
        Procesos {
            id: procesos
            ficha: ficha
            datos: ficha.datos
            monitor: elMonitor
            y: 39
            arriba: abajo.y + y
            width: parent.width
            height: parent.height - y
            // Como la clasificacion de osu! (BeatmapLeaderboardWedge): se funde; los renglones entran por su cuenta.
            enabled: ficha.pestana === "procesos"
            opacity: enabled ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
            activa: enabled && !ficha.v.saliendo
        }

        // -- detalles, como la hoja de la cancion (BeatmapMetadataWedge)
        Item {
            enabled: ficha.pestana === "detalles"
            opacity: enabled ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Movimiento.ms(300); easing.type: Easing.OutQuint } }
            transform: Translate { x: -100 * (1 - hoja.parent.opacity) }
            y: 40
            width: parent.width
            height: 174
            Cuna { borde: ficha.derecha; enY: abajo.y + parent.y; parte: 0.916; height: parent.height }
            Grid {
                id: hoja
                x: 12
                y: 16
                width: ficha.derecha * 0.916 - 104
                columns: 3
                rowSpacing: 10
                component Renglon: Item {
                    property alias titulo: t.text
                    property alias texto: d.text
                    width: hoja.width / 3
                    height: visible ? 28 : 0
                    Letra { id: t; y: -1; osu: 14; peso: Font.Bold; font.letterSpacing: -0.3 }
                    Letra { id: d; y: 13; width: parent.width - 10; osu: 14; peso: Font.Medium; tono: Tema.contenido }
                }
                Renglon { titulo: "Programa"; texto: ficha.app ? ficha.v.programa(ficha.app) : "-" }
                Renglon { titulo: "Identificador"; texto: ficha.app?.id ?? "-" }
                Renglon { titulo: "Categorías"; texto: ficha.app ? [...ficha.app.entrada.categories].join(", ") || "-" : "-" }
            }
            Column {
                x: 12
                y: 54
                spacing: 10
                Renglon { width: hoja.width; titulo: "Descripción"; texto: ficha.app?.entrada.comment || "-" }
                Renglon { width: hoja.width; titulo: "Comando"; texto: ficha.app ? ficha.app.entrada.command.join(" ") : "-" }
                Renglon { width: hoja.width; titulo: "Palabras clave"; texto: ficha.app ? [...ficha.app.entrada.keywords].join(", ") || "-" : "-" }
            }
        }
    }
}
