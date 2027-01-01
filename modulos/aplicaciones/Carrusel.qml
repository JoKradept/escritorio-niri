import QtQuick
import Quickshell
import qs.nucleo
import "util.js" as Util

// Carrusel de canciones de osu!, con aplicaciones. No recorta: las tarjetas pasan por detras
// de los filtros y del pie. Las sangrias son las de Panel.updateXOffset.
Item {
    id: carrusel
    property var v
    property var datos

    property bool colocado: false       // antes de centrarse se ven otras tarjetas: esas no se arman
    Component.onCompleted: { v.centrar(); colocado = true; Qt.callLater(() => v.lista = true); }     // al abrir, sin animacion
    // Donde queda la elegida, medido en las capturas del juego (0.525 de la altura).
    function centrar(y) { rec.meta = y - height * 0.525; }

    readonly property real corrido: rec.valor
    // Topes medidos en osu!: hasta arriba la primera tarjeta empieza a 2/3 de la altura; hasta
    // abajo la ultima termina a 1/3.
    readonly property real desde: -height * 0.66
    readonly property real hasta: Math.max(desde + 1, v.plano.total - height * 0.34)
    // Cuanto se mete a la derecha lo que tiene su centro a esa altura.
    // De medio en medio punto: el ancho de la tarjeta depende de esto, y cada cambio la vuelve a medir toda.
    function curvaEn(y) { return Math.round(Util.curva(Math.max(0, Math.min(height, y)), height) * 2) / 2; }

    Recorrido {
        id: rec
        minimo: carrusel.desde
        maximo: carrusel.hasta
        animar: carrusel.v.lista
        porMuesca: 210              // 3 tarjetas por paso
        finura: 2
        // Arrastrando sigue al cursor de cerca; con la rueda se desliza.
        decae: agarre.pressed || derecho.pressed ? 0.02 : 0.01
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: r => rec.rueda(r) }

    Salientes { id: salientes; lista: carrusel.v.filas }
    Repeater {
        id: tarjetas
        model: ScriptModel { values: salientes.mostradas; objectProp: "clave" }
        Item {
            id: fila
            required property var modelData
            required property int index
            readonly property var app: modelData.app
            readonly property bool esCuenta: modelData.cuenta === true
            readonly property bool esGrupo: app === null && !esCuenta
            readonly property bool abierta: esGrupo && modelData.grupo === carrusel.v.abierto
            readonly property bool elegida: !esGrupo && modelData.clave === carrusel.v.elegida
            // Las curvas de osu!: el lugar se acerca a la mitad cada 50 ms (Carousel), la sangria en 400 ms (Panel).
            Traslado { id: viaje; fuera: fila.index >= carrusel.v.filas.length }
            readonly property real sitio: lugar + viaje.desde
            property real ultimo: 0
            property real ultimoAlto: 0
            onSitioChanged: if (!viaje.fuera) ultimo = sitio
            onHeightChanged: if (!viaje.fuera) ultimoAlto = height
            property real lugar: viaje.fuera ? ultimo : carrusel.v.plano.pos[fila.index] ?? 0
            Behavior on lugar { enabled: fila.viva && carrusel.v.lista; NumberAnimation { duration: Movimiento.ms(500); easing.type: Easing.OutExpo } }
            property real adentro: fila.abierta ? 35 : fila.esGrupo ? 135 : fila.elegida ? 55 : 155
            Behavior on adentro { enabled: fila.viva && carrusel.v.lista; NumberAnimation { duration: Movimiento.ms(400); easing.type: Easing.OutQuint } }
            property bool viva: false

            y: sitio - carrusel.corrido
            opacity: viaje.opacidad
            enabled: !viaje.fuera
            x: adentro + viaje.corrida + carrusel.curvaEn(y + 36)
            width: carrusel.width - x + 12              // se sale un poco por la orilla
            height: viaje.fuera ? ultimoAlto : carrusel.v.plano.alto[index] ?? 0
            visible: y + height > 60 && y < carrusel.height - 30
            // Se arma hasta que se va a ver, y ya no se desarma.
            property bool vista: false
            readonly property bool seVe: visible && carrusel.colocado
            onSeVeChanged: if (seVe) vista = true
            // Como en osu! (Carousel.cs): los grupos al frente y, entre tarjetas, la mas cercana a la elegida.
            z: viaje.fuera ? -1000 : (esGrupo ? 2 : 1) - Math.abs((carrusel.v.plano.pos[index] ?? 0) - (carrusel.v.plano.pos[carrusel.v.indice] ?? 0)) / carrusel.height

            Component.onCompleted: {
                viva = true;
                if (seVe) vista = true;
                const arriba = carrusel.v.lista ? tarjetas.itemAt(index - 1) : null;
                viaje.nacer(arriba ? arriba.sitio - lugar : 0);
            }

            Loader {
                active: fila.esGrupo && fila.vista
                width: parent.width
                sourceComponent: TarjetaGrupo {
                    titulo: fila.modelData.grupo
                    cuantos: fila.modelData.cuantas
                    tono: Tema[fila.modelData.tono]
                    abierta: fila.abierta
                    margenDerecho: 44
                    activeFocusOnTab: false
                    onPulsada: if (!carrusel.v.segundoClic()) carrusel.v.alternarGrupo(fila.modelData.grupo)
                }
            }
            Loader {
                active: fila.esCuenta && fila.vista
                width: parent.width
                // Lee v.cuenta: el modelo no rehace el renglon cuando solo cambia el resultado.
                sourceComponent: TarjetaImagen {
                    activeFocusOnTab: false
                    titulo: carrusel.v.cuenta?.texto ?? ""
                    subtitulo: "Enter copia el resultado"
                    glifo: "󰃬"
                    tono: Tema.morado
                    elegida: fila.elegida
                    onPulsada: carrusel.v.tocar("=")
                }
            }
            Loader {
                active: fila.app !== null && fila.vista
                width: parent.width
                sourceComponent: Item {
                    TarjetaImagen {
                        readonly property var ventanas: carrusel.datos.ventanas(fila.app)
                        width: parent.width
                        activeFocusOnTab: false
                        titulo: fila.app.nombre
                        subtitulo: fila.app.detalle || fila.app.id
                        readonly property string foto: carrusel.datos.disenoDe(fila.app)?.fondos?.[0] ?? ""
                        imagen: foto !== "" ? "file://" + foto.split("/").map(encodeURIComponent).join("/") : fila.app.icono
                        difuminar: foto === ""
                        icono: fila.app.icono
                        glifo: "󰣆"
                        marca: fila.app.favorita ? "󰋑" : ""
                        insignia: fila.app.categoria
                        tono: Tema[fila.app.tono]
                        elegida: fila.elegida
                        // Una pildora por accion, como las dificultades; las huecas son sus ventanas
                        // abiertas y un clic va a ellas.
                        readonly property int nAcciones: fila.app.acciones.length + 1
                        elementos: [{ tono: carrusel.v.tonoAccion(-1), texto: "Abrir" }]
                            .concat(fila.app.acciones.map((a, i) => ({ tono: carrusel.v.tonoAccion(i), texto: a.name })))
                            .concat(ventanas.map(x => ({ tono: "#ffffff", vacio: true, texto: "Ir a: " + x.title })))
                        onPulsadoElemento: i => {
                            if (i >= nAcciones) { ventanas[i - nAcciones].activate(); carrusel.v.cerrar(); return; }
                            carrusel.v.elegir(fila.modelData.clave);
                            carrusel.v.accion = i - 1;
                            carrusel.v.centrar();
                        }
                        onPulsada: carrusel.v.tocar(fila.modelData.clave)
                    }
                    // Abrir y sus acciones, como las dificultades de la cancion.
                    Repeater {
                        model: fila.elegida ? fila.app.acciones.length + 1 : 0
                        Subtarjeta {
                            id: sub
                            required property int index
                            readonly property int cual: index - 1       // -1: abrir la aplicacion
                            readonly property int usos: carrusel.datos.usosDe(fila.app, cual)
                            y: 75 + index * 48
                            opacity: sale.opacidad
                            Llegada { id: sale; distancia: 0; escalon: 0; dura: 400 }
                            Component.onCompleted: sale.entrar(0)
                            // La elegida sobresale (70); las otras quedan mas adentro (145).
                            property real sobresale: (elegida ? 70 : 145) - 55
                            Behavior on sobresale { NumberAnimation { duration: Movimiento.ms(400); easing.type: Easing.OutQuint } }
                            // La curva a su propia altura; la de su tarjeta ya viene en `fila.x`.
                            x: sobresale + sale.corrida + carrusel.curvaEn(fila.y + y + height / 2) - carrusel.curvaEn(fila.y + 36)
                            width: parent.width - x
                            texto: carrusel.v.nombreAccion(cual)
                            detalle: "con " + carrusel.v.programa(fila.app)
                            rango: usos > 0 ? carrusel.datos.rango(usos) : ""
                            icono: "󰓎"
                            cifra: "" + usos
                            parte: usos / carrusel.datos.masUsos
                            tono: carrusel.v.tonoAccion(cual)
                            elegida: carrusel.v.accion === cual
                            onPulsada: carrusel.v.tocarAccion(cual)
                        }
                    }
                }
            }
        }
    }

    // ---- barra de scroll
    Item {
        id: barra
        z: 3                    // encima de las tarjetas
        readonly property real libre: height - tope.height
        visible: carrusel.v.plano.total > carrusel.height * 0.6
        // Pone la orilla de arriba del tope en `y`.
        function llevar(y) { rec.meta = carrusel.desde + Math.max(0, Math.min(1, y / libre)) * (carrusel.hasta - carrusel.desde); }
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.rightMargin: 3.5
        anchors.topMargin: 178
        anchors.bottomMargin: 146           // hasta la galleta
        width: 16
        Rectangle {
            id: tope
            anchors.right: parent.right
            width: 9
            height: Math.max(29, barra.height * Math.min(0.1, carrusel.height / (carrusel.v.plano.total + carrusel.height) / 4))
            y: barra.libre * Math.max(0, Math.min(1, (carrusel.corrido - carrusel.desde) / (carrusel.hasta - carrusel.desde)))
            radius: width / 2
            color: agarre.pressed ? Tema.acento : agarre.containsMouse ? "#ffffff" : "#b8b8bd"
            Behavior on color { ColorAnimation { duration: Movimiento.ms(100) } }
        }
        MouseArea {
            id: agarre
            anchors.fill: parent
            hoverEnabled: true
            property real tomado: 0
            onPressed: m => {
                const dentro = m.y >= tope.y && m.y <= tope.y + tope.height;
                tomado = dentro ? m.y - tope.y : tope.height / 2;
                if (!dentro) barra.llevar(m.y - tomado);
            }
            onPositionChanged: m => { if (pressed) barra.llevar(m.y - tomado); }
        }
    }

    // Clic derecho en cualquier parte de la lista: la barra va a la altura del cursor, y
    // manteniendolo se arrastra, como en osu!. Los demas clics pasan a las tarjetas.
    MouseArea {
        id: derecho
        z: 4
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        enabled: barra.visible
        onPressed: m => barra.llevar(m.y - barra.y - tope.height / 2)
        onPositionChanged: m => { if (pressed) barra.llevar(m.y - barra.y - tope.height / 2); }
    }

    Letra {
        visible: carrusel.v.filas.length === 0
        anchors.centerIn: parent
        text: "Nada coincide"
        osu: 22
        peso: Font.DemiBold
        tono: Tema.contenido
    }
}
