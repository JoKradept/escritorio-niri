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
    readonly property real derecha: v.colIzq + 7                // la orilla derecha, en y = 0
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
        height: 245
        transform: Translate { x: entra1.corrida }
        opacity: entra1.opacidad
        Llegada { id: entra1; distancia: -150; respuesta: 0.5; freno: 1 }
        Component.onCompleted: entra1.entrar(0)

        // Inclinada como en el juego: su orilla izquierda queda fuera de la pantalla.
        Cuna { x: -80; y: -10; height: 255; width: ficha.derecha - x - ficha.k * (y + height / 2) }
        MouseArea { width: ficha.derecha - 50; height: parent.height; acceptedButtons: Qt.AllButtons }

        Item {
            width: parent.width
            height: parent.height
            opacity: ficha.arribaVe === "app" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { Fundido {} }
            Insignia { x: 16.5; y: 55; height: 15; recta: true; mayusculas: true; tono: ficha.app ? Tema[ficha.app.tono] : Tema.lima; texto: ficha.app ? ficha.app.categoria : "—" }
            Letra { x: 16.5; y: 74; width: ficha.derecha - 60; text: ficha.app ? ficha.app.nombre : "Nada elegido"; osu: 33; peso: Font.Medium }
            Letra { x: 17.5; y: 107; width: ficha.derecha - 70; text: ficha.app ? ficha.app.detalle || ficha.app.id : ""; osu: 18; peso: Font.Bold }
            Row {
                y: 129
                spacing: 7
                DatoCuna { conFondo: true; margen: 16.5; icono: "󰼛"; texto: ficha.app ? ficha.app.usos + (ficha.app.usos === 1 ? " vez" : " veces") : "0" }
                DatoCuna {
                    conFondo: true
                    pulsable: ficha.app !== null
                    activo: ficha.app?.favorita ?? false
                    icono: activo ? "󰋑" : "󰋕"
                    texto: activo ? "Favorita" : "Agregar"
                    onPulsado: { ficha.datos.alternarFavorita(ficha.app); ficha.v.enfocar(); }
                }
                Item { width: 2; height: 1 }
                DatoCuna { icono: "󰅐"; texto: ficha.app ? Util.hace(ficha.app.ultimo, ficha.ahora.getTime()) : "—" }
                Item { width: 2; height: 1 }
                DatoCuna { icono: "󰖲"; texto: ficha.ventanas.length === 0 ? "cerrada" : ficha.ventanas.length === 1 ? "1 ventana" : ficha.ventanas.length + " ventanas" }
            }

            // Lo que se va a abrir y sus numeros
            Cuna { x: -80; y: 163; height: 82; width: ficha.derecha - x - ficha.k * (y + height / 2) }
            Row {
                x: 17
                y: 168
                height: 18
                spacing: 6
                Insignia { anchors.verticalCenter: parent.verticalCenter; recta: true; height: 18; icono: "󰓎"; texto: "" + ficha.usos; tono: ficha.tono; tonoTexto: ficha.tono.hslLightness < 0.52 ? Tema.amarillo : Tema.textoSobreColor }
                Letra { anchors.verticalCenter: parent.verticalCenter; text: ficha.app ? ficha.v.nombreAccion(ficha.v.accion) : ""; osu: 16; peso: Font.Bold; tono: ficha.tono.hslLightness < 0.5 ? Qt.lighter(ficha.tono, 1.6) : ficha.tono }
                Letra { anchors.verticalCenter: parent.verticalCenter; text: "con"; osu: 16; peso: Font.Medium; tono: ficha.tono.hslLightness < 0.5 ? Qt.lighter(ficha.tono, 1.6) : ficha.tono }
                Letra { anchors.verticalCenter: parent.verticalCenter; text: ficha.app ? ficha.v.programa(ficha.app) : ""; osu: 16; peso: Font.Bold; tono: Tema.girar("#a6c5d9") }
            }
            Forma { x: -80; y: 191; height: 52; width: ficha.derecha - 2 - x - ficha.k * (y + height / 2); radius: 8; color: Tema.alfa(Tema.fondo, 0.8) }
            Row {
                x: 16.5
                y: 199.5
                spacing: 9
                Estadistica { width: 64; etiqueta: "Ventanas"; texto: "" + ficha.ventanas.length; parte: ficha.ventanas.length / 5; tono: ficha.tono }
                Estadistica { width: 64; etiqueta: "Acciones"; texto: ficha.app ? "" + ficha.app.acciones.length : "0"; parte: (ficha.app?.acciones.length ?? 0) / 6; tono: ficha.tono }
                Estadistica { width: 64; etiqueta: "Procesos"; texto: "" + (ficha.gasta?.procesos ?? 0); parte: (ficha.gasta?.procesos ?? 0) / 30; tono: ficha.tono }
            }
            Row {
                anchors.right: parent.left
                anchors.rightMargin: -(ficha.derecha - 64)
                y: 199.5
                spacing: 9
                Estadistica { etiqueta: "Uso"; texto: Math.round(100 * (ficha.app?.usos ?? 0) / Math.max(1, ficha.datos.totalUsos)) + " %"; parte: (ficha.app?.usos ?? 0) / Math.max(1, ficha.datos.totalUsos); tono: ficha.tono }
                Estadistica { etiqueta: "Memoria"; texto: ficha.gasta ? Util.memoria(ficha.gasta.ram) : "—"; parte: (ficha.gasta?.ram ?? 0) / 4096; tono: ficha.tono }
                Estadistica { etiqueta: "Procesador"; texto: ficha.gasta ? ("" + ficha.gasta.cpu).replace(".", ",") + " %" : "—"; parte: (ficha.gasta?.cpu ?? 0) / 25; tono: ficha.tono }
                Estadistica { etiqueta: "Abierta"; texto: ficha.gasta ? Util.duracion(ficha.gasta.desde) : "—"; parte: (ficha.gasta?.desde ?? 0) / 28800; tono: ficha.tono }
            }
        }
        Loader {
            x: 16.5
            y: 80
            width: ficha.derecha - ficha.k * 245 - x - 22
            active: ficha.arribaVe === "equipo" || opacity > 0
            opacity: ficha.arribaVe === "equipo" ? 1 : 0
            Behavior on opacity { Fundido {} }
            sourceComponent: Equipo { monitor: elMonitor }
        }
        Insignia { visible: ficha.arribaVe === "equipo"; x: 16.5; y: 55; height: 15; recta: true; mayusculas: true; tono: Tema.azul; texto: "Equipo" }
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
        y: 252
        width: parent.width
        height: parent.height - y
        transform: Translate { x: entra2.corrida }
        opacity: entra2.opacidad
        Llegada { id: entra2; distancia: -150; respuesta: 0.55; freno: 1 }
        Component.onCompleted: entra2.entrar(1)

        Pestanas {
            x: 16.5
            y: -2
            compacta: true
            opciones: [{ valor: "detalles", texto: "Detalles" }].concat(ficha.conProcesos ? [{ valor: "procesos", texto: "Procesos" }] : [], [{ valor: "nada", texto: "Ocultar" }])
            valor: ficha.pestana
            activeFocusOnTab: false
            onElegido: p => { ficha.datos.guardar({ abajo: p }); ficha.v.enfocar(); }
        }
        Row {
            id: controles
            // La orilla derecha sigue la diagonal de la ficha.
            x: ficha.derecha - ficha.k * (abajo.y + 15) - 5 - width
            spacing: 6
            opacity: ficha.pestana === "procesos" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { Fundido {} }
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
            y: 37.5
            arriba: abajo.y + y
            width: parent.width
            height: parent.height - y
            visible: ficha.pestana === "procesos"
            activa: visible && !ficha.v.saliendo
        }

        // -- detalles
        Item {
            visible: ficha.pestana === "detalles"
            y: 38
            width: parent.width
            height: 250
            Cuna { x: -80; height: parent.height; width: ficha.derecha - x - ficha.k * (abajo.y + parent.y + height / 2) }
            Column {
                x: 16.5
                y: 12
                spacing: 9
                width: ficha.derecha - 130
                component Renglon: Column {
                    property alias titulo: t.text
                    property alias texto: d.text
                    width: parent.width
                    visible: texto !== ""
                    Letra { id: t; osu: 14; peso: Font.Bold; tono: Tema.contenido }
                    Letra { id: d; width: parent.width; osu: 16; peso: Font.Medium; wrapMode: Text.Wrap; maximumLineCount: 2 }
                }
                Renglon { titulo: "Descripción"; texto: ficha.app?.entrada.comment ?? "" }
                Renglon { titulo: "Comando"; texto: ficha.app ? ficha.app.entrada.command.join(" ") : "" }
                Renglon { titulo: "Identificador"; texto: ficha.app?.id ?? "" }
                Renglon { titulo: "Palabras clave"; texto: ficha.app ? [...ficha.app.entrada.keywords].join(", ") : "" }
                Renglon { titulo: "Categorías"; texto: ficha.app ? [...ficha.app.entrada.categories].join(", ") : "" }
            }
        }
    }
}
