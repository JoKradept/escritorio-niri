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

    Component.onCompleted: { v.centrar(); Qt.callLater(() => v.lista = true); }     // al abrir, sin animacion
    // Donde queda la elegida, medido en las capturas del juego (0.525 de la altura).
    function centrar(y) { rec.meta = y - height * 0.525; }

    readonly property real corrido: rec.valor
    // Topes medidos en osu!: hasta arriba la primera tarjeta empieza a 2/3 de la altura; hasta
    // abajo la ultima termina a 1/3.
    readonly property real desde: -height * 0.66
    readonly property real hasta: Math.max(desde + 1, v.plano.total - height * 0.34)
    // Cuanto se mete a la derecha lo que tiene su centro a esa altura.
    function curvaEn(y) { return Util.curva(Math.max(0, Math.min(height, y)), height); }

    Recorrido {
        id: rec
        minimo: carrusel.desde
        maximo: carrusel.hasta
        animar: carrusel.v.lista
        porMuesca: 210              // 3 tarjetas por paso
        finura: 2
        // Arrastrando sigue al cursor de cerca; con la rueda se desliza.
        respuesta: agarre.pressed || derecho.pressed ? 0.14 : 0.22
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: r => rec.rueda(r) }

    Repeater {
        model: ScriptModel { values: carrusel.v.filas; objectProp: "clave" }
        Item {
            id: fila
            required property var modelData
            required property int index
            readonly property var app: modelData.app
            readonly property bool esCuenta: modelData.cuenta === true
            readonly property bool esGrupo: app === null && !esCuenta
            readonly property bool abierta: esGrupo && modelData.grupo === carrusel.v.abierto
            readonly property bool elegida: !esGrupo && modelData.clave === carrusel.v.elegida
            readonly property real lugar: cambia.valor
            Resorte { id: cambia; meta: carrusel.v.plano.pos[fila.index] ?? 0; animar: fila.viva; respuesta: 0.42; freno: 0.95; minimo: 0.3 }
            readonly property real adentro: asoma.valor
            Resorte { id: asoma; meta: fila.abierta ? 40 : fila.esGrupo ? 90 : fila.elegida ? 55 : fila.tocada ? 142 : 155; respuesta: 0.42; freno: 0.9 }
            property bool tocada: false                 // con el raton encima se asoma un poco
            Llegada { id: llegada; distancia: 640; escalon: 42; respuesta: 0.55; freno: 0.95 }
            property bool viva: false

            y: lugar - carrusel.corrido
            x: adentro + llegada.corrida + carrusel.curvaEn(y + 36)
            width: carrusel.width - x + 12              // se sale un poco por la orilla
            height: carrusel.v.plano.alto[index] ?? 0
            visible: y + height > 60 && y < carrusel.height - 30
            // Se arma hasta que se va a ver, y ya no se desarma.
            property bool vista: false
            onVisibleChanged: if (visible) vista = true
            z: elegida ? 1 : 0

            // Al abrir entran en ola desde el centro; las que llegan al buscar, juntas.
            Component.onCompleted: {
                viva = true;
                if (visible) vista = true;
                if (!carrusel.v.lista) { llegada.escalon = 18; llegada.respuesta = 0.4; }
                llegada.entrar(carrusel.v.lista ? Math.min(8, modelData.de !== "" ? modelData.n : 0) * 0.6
                                                : Math.min(8, Math.abs(index - Math.max(0, carrusel.v.indice))));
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
                    onEncimaChanged: fila.tocada = encima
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
                    onEncimaChanged: fila.tocada = encima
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
                        onEncimaChanged: fila.tocada = encima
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
                            Llegada { id: sale; distancia: 180; respuesta: 0.4; freno: 0.95 }
                            Component.onCompleted: { if (!carrusel.v.lista) { sale.escalon = 16; sale.respuesta = 0.3; } sale.entrar(index + 1); }
                            // La elegida sobresale (70); las otras quedan mas adentro (145).
                            Resorte { id: sobresale; meta: (sub.elegida ? 70 : sub.encima ? 133 : 145) - 55; respuesta: 0.42; freno: 0.9 }
                            // La curva a su propia altura; la de su tarjeta ya viene en `fila.x`.
                            x: sobresale.valor + sale.corrida + carrusel.curvaEn(fila.y + y + height / 2) - carrusel.curvaEn(fila.y + 36)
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
        z: 2                    // encima de la tarjeta elegida, que lleva z 1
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
            width: engorda.valor
            Resorte { id: engorda; meta: agarre.pressed ? 13 : agarre.containsMouse ? 11 : 9; tipo: "vivo" }
            height: Math.max(29, barra.height * Math.min(0.1, carrusel.height / (carrusel.v.plano.total + carrusel.height) / 4))
            y: barra.libre * Math.max(0, Math.min(1, (carrusel.corrido - carrusel.desde) / (carrusel.hasta - carrusel.desde)))
            radius: width / 2
            color: agarre.containsMouse || agarre.pressed ? "#ffffff" : "#b8b8bd"
            Behavior on color { Tinte {} }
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
        z: 3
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
