import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.nucleo

// Modulo "paleta": muestra todos los componentes de nucleo/ en sus estados.
// Para revisar el estilo cuando se cambie Tema.qml o un componente.
//   qs -c escritorio ipc call paleta alternar
//
// Cada componente va en su propia tarjeta (Muestra), una debajo de otra en columnas de ancho fijo:
//   - si algo crece hacia abajo (una notificacion que se extiende, un grupo que se abre), solo
//     empuja hacia abajo lo que esta debajo en su columna; nada se corre de lado;
//   - si algo crece de lado, no cambia el alto de nada (no hay renglones que se reacomoden).
// Las columnas tienen alto fijo y cada una se desplaza sola con la rueda; si no caben a lo ancho,
// se recorren de lado (Shift+rueda).
Lanzador {
    id: lanzador
    nombre: "paleta"

    // Para revisar la lista abierta sin hacer clic:
    //   qs -c escritorio ipc call paleta-prueba abrirSelector
    property var selectorPrueba: null
    property var selectorPrueba2: null  // el de la lista sin fondo
    property int altoPrueba: 0          // >0: alto de las columnas (para revisar sin desplazar)
    IpcHandler {
        target: "paleta-prueba"
        function abrirSelector(): void { if (lanzador.selectorPrueba) lanzador.selectorPrueba.abrir(); }
        function abrirSelectorSinFondo(): void { if (lanzador.selectorPrueba2) lanzador.selectorPrueba2.abrir(); }
        function alto(n: int): void { lanzador.altoPrueba = n; }
    }

    // Notificaciones de mentira (lo mismo que trae una de verdad).
    function avisoDe(d) {
        return Object.assign({ appName: "", summary: "", body: "", image: "", appIcon: "", desktopEntry: "",
                               actions: [], hasInlineReply: false, inlineReplyPlaceholder: "", urgency: 1,
                               sendInlineReply: t => console.log("respuesta:", t), dismiss: () => {} }, d);
    }

    readonly property int anchoColumna: 400

    panel: Component {
        Panel {
            id: panel
            pantalla: lanzador.pantalla
            titulo: "Paleta de componentes"
            descripcion: "Para pedir uno, di el componente y el nombre de su tarjeta: «Selector flotante», «Interruptor lateral». Todo se puede usar."
            icono: "󰏘"
            tono: Tema.amarillo
            ancho: Math.min((lanzador.pantalla?.width ?? 1920) - 80, 4 * lanzador.anchoColumna + 3 * 26 + 48 + 2 + sobra)
            // Lo que las columnas salen por la izquierda abajo (paralelogramos).
            readonly property real sobra: Tema.inclinacion * lado.height + 12

            onCerrar: lanzador.cerrar()

            accesorios: Row {
                spacing: 8
                Chip { anchors.verticalCenter: parent.verticalCenter; relleno: true; tono: Tema.amarillo; texto: "inclinación " + Tema.inclinacion }
                Boton { texto: "Animaciones"; icono: "󰐊"; onPulsado: Paneles.abrir("animaciones") }
            }

            // Alto fijo: lo de adentro nunca cambia el tamano del panel.
            Flickable {
                id: lado
                Layout.fillWidth: true
                Layout.preferredHeight: lanzador.altoPrueba > 0 ? lanzador.altoPrueba
                                       : Math.min(760, (lanzador.pantalla?.height ?? 1080) - 240)
                contentWidth: columnas.implicitWidth + panel.sobra
                contentHeight: height
                contentX: recLado.valor
                interactive: false
                clip: contentWidth > width
                Recorrido { id: recLado; maximo: Math.max(0, lado.contentWidth - lado.width) }
                // Shift+rueda, o la rueda de lado del touchpad, recorre las columnas (debajo de todo:
                // solo le llega lo que nadie uso).
                MouseArea {
                    width: lado.contentWidth
                    height: lado.height
                    acceptedButtons: Qt.NoButton
                    onWheel: w => {
                        const d = w.angleDelta.x !== 0 ? w.angleDelta.x : ((w.modifiers & Qt.ShiftModifier) ? w.angleDelta.y : 0);
                        if (d === 0) { w.accepted = false; return; }
                        recLado.mover(-d / 120 * 160);
                    }
                }

                RowLayout {
                    id: columnas
                    x: panel.sobra
                    height: lado.height
                    spacing: 26

                    // ---- columna 1: botones y avisos
                    Columna {
                        ancho: lanzador.anchoColumna
                        titulo: "Botones y avisos"
                        icono: "󰆽"
                        tono: Tema.rosa

                        Muestra {
                            nombre: "Botón"
                            Row {
                                spacing: 10
                                Variante { nombre: "normal"; Boton { texto: "Aplicar"; icono: "󰐊" } }
                                Variante { nombre: "primario"; Boton { texto: "Aplicar"; primario: true } }
                                Variante { nombre: "relieve"; Boton { texto: "Aplicar"; relieve: true } }
                            }
                            Row {
                                spacing: 10
                                Variante { nombre: "alternable"; Boton { texto: "Aplicar"; alternable: true; onPulsado: marcado = !marcado } }
                                Variante { nombre: "peligro"; Boton { texto: "Aplicar"; peligro: true } }
                            }
                        }
                        Muestra { nombre: "Botón volver"; BotonVolver {} }
                        Muestra {
                            nombre: "Botón de pie (clic)"
                            Row {
                                Layout.topMargin: 6
                                spacing: 8
                                BotonPie { width: 100; texto: "Mods"; icono: "󰓡"; tono: Tema.lima; onPulsado: activo = !activo }
                                BotonPie { width: 100; texto: "Aleatorio"; icono: "󰒝"; tono: Tema.azul; onPulsado: activo = !activo }
                                BotonPie { width: 100; texto: "Opciones"; icono: "󰒓"; tono: "#8c66ff"; onPulsado: activo = !activo }
                            }
                        }
                        Muestra {
                            nombre: "Botón de pie al revés"
                            nota: "orilla: \"arriba\", para un panel superior"
                            Row {
                                spacing: 8
                                BotonPie { width: 100; orilla: "arriba"; texto: "Mods"; icono: "󰓡"; tono: Tema.lima; onPulsado: activo = !activo }
                                BotonPie { width: 100; orilla: "arriba"; texto: "Aleatorio"; icono: "󰒝"; tono: Tema.azul; onPulsado: activo = !activo }
                                BotonPie { width: 100; orilla: "arriba"; texto: "Opciones"; icono: "󰒓"; tono: "#8c66ff"; onPulsado: activo = !activo }
                            }
                        }
                        Muestra {
                            nombre: "Botón de barra"
                            Row {
                                id: barrita
                                property int cual: 0
                                spacing: 2
                                Repeater {
                                    model: [{ i: "󰋜", t: "Inicio", c: 0 }, { i: "󰝚", t: "Música", c: 0 }, { i: "󰍡", t: "Mensajes", c: 3 }, { i: "󰒓", t: "Ajustes", c: 0 }]
                                    BotonBarra {
                                        required property var modelData
                                        required property int index
                                        icono: modelData.i
                                        texto: modelData.t
                                        cuenta: modelData.c
                                        activo: barrita.cual === index
                                        onPulsado: barrita.cual = index
                                    }
                                }
                            }
                        }
                        Muestra {
                            nombre: "Botón de aviso"
                            Row {
                                spacing: 6
                                BotonAviso { texto: "Abrir"; icono: "󰏌"; tono: Tema.rosa }
                                BotonAviso { texto: "Copiar"; icono: "󰆏"; tono: Tema.morado }
                                BotonAviso { texto: "Responder"; icono: "󰑚"; tono: Tema.lima }
                            }
                        }
                        Muestra {
                            nombre: "Chip"
                            Row {
                                spacing: 10
                                Variante { nombre: "normal"; Chip { texto: "Clic para elegir"; pulsable: true; onPulsado: elegido = !elegido } }
                                Variante { nombre: "relleno"; Chip { texto: "Conectado"; icono: "󰄬"; relleno: true; tono: Tema.exito } }
                            }
                        }
                        Muestra {
                            nombre: "Insignia"
                            nota: "Con el ratón encima sale el Globo"
                            Item {
                                implicitWidth: ins.width
                                implicitHeight: 24
                                Insignia { id: ins; anchors.verticalCenter: parent.verticalCenter; icono: "󰓎"; texto: "5,94"; tono: Tema.rosa }
                                HoverHandler { id: sobreInsignia }
                                Globo { visible: sobreInsignia.hovered; texto: "5,94 estrellas" }
                            }
                        }
                        Muestra {
                            nombre: "Aviso"
                            Aviso {
                                id: avi
                                Layout.fillWidth: true
                                icono: "󰄬"; tono: Tema.exito; texto: "Entra y sale deslizándose"
                                accesorios: Boton { texto: "Repetir"; onPulsado: { avi.mostrar = false; vuelve.restart(); } }
                                Timer { id: vuelve; interval: 700; onTriggered: avi.mostrar = true }
                            }
                        }
                        Muestra { nombre: "Aviso orilla"; Aviso { Layout.fillWidth: true; icono: "󰀦"; texto: "Con contorno"; orilla: true } }
                        Muestra { nombre: "Reloj"; nota: "Hora y fecha"; Reloj {} }
                        Muestra {
                            nombre: "Tira"
                            Tira {
                                elementos: [Tema.azul, Tema.lima, Tema.amarillo, Tema.rosa, Tema.morado].map((c, i) => ({ tono: c, texto: "Escritorio " + (i + 1), vacio: i === 4 }))
                                actual: 1
                                onPulsado: i => actual = i
                            }
                        }
                        Muestra {
                            nombre: "Tira con icono y sobrantes"
                            Tira {
                                icono: "󰊴"
                                maximo: 6
                                elementos: Array.from({ length: 14 }, (_, i) => ({ tono: Qt.hsla(0.55 + i * 0.035, 0.75, 0.62, 1), texto: "Mapa " + (i + 1) }))
                                actual: 0
                                onPulsado: i => actual = i
                            }
                        }
                    }

                    // ---- columna 2: elegir
                    Columna {
                        ancho: lanzador.anchoColumna
                        titulo: "Elegir"
                        icono: "󰒓"
                        tono: Tema.azul

                        Muestra {
                            nombre: "Interruptor"
                            Row {
                                spacing: 18
                                Variante { nombre: "normal"; Interruptor { activo: true; onCambiado: v => activo = v } }
                                Variante { nombre: "relieve"; Interruptor { relieve: true; activo: true; onCambiado: v => activo = v } }
                                Variante { nombre: "lateral"; Interruptor { relieveLateral: true; activo: true; onCambiado: v => activo = v } }
                                Variante { nombre: "píldora"; Interruptor { pildora: true; tono: Tema.amarillo; activo: true; onCambiado: v => activo = v } }
                            }
                        }
                        Muestra {
                            nombre: "Pestañas"
                            Pestanas {
                                property string v: "clasif"
                                opciones: [{ valor: "det", texto: "Detalles" }, { valor: "clasif", texto: "Clasificación" }, { valor: "mods", texto: "Mods" }]
                                valor: v
                                onElegido: x => v = x
                            }
                        }
                        Muestra {
                            nombre: "Segmentos"
                            Segmentos {
                                property string v: "b"
                                opciones: [{ valor: "a", texto: "Uno" }, { valor: "b", texto: "Dos" }, { valor: "c", texto: "El tercero" }]
                                valor: v
                                onElegido: x => v = x
                            }
                        }
                        Muestra {
                            nombre: "Segmentos relieve"
                            Segmentos {
                                property string v: "b"
                                relieve: true
                                opciones: [{ valor: "a", texto: "Uno" }, { valor: "b", texto: "Dos" }, { valor: "c", texto: "El tercero" }]
                                valor: v
                                onElegido: x => v = x
                            }
                        }
                        // Tres cosas que se combinan: boton (normal, relieve), lista (caja, flotante) y
                        // seleccion (suave, llena).
                        Muestra {
                            nombre: "Selector"
                            nota: "normal · lista caja · selección suave"
                            Selector {
                                id: sel
                                Component.onCompleted: lanzador.selectorPrueba = sel
                                property string v: "dos"
                                titulo: "Título"
                                anchoValor: 190
                                opciones: ["uno", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "once", "doce"]
                                          .map(t => ({ valor: t, texto: "Opción " + t }))
                                valor: v
                                onElegido: x => v = x
                            }
                        }
                        Muestra {
                            nombre: "Selector flotante"
                            nota: "relieve · lista flotante · selección llena"
                            Selector {
                                id: selSin
                                Component.onCompleted: lanzador.selectorPrueba2 = selSin
                                property string v: "fecha"
                                relieve: true
                                listaSinFondo: true
                                anchoValor: 190
                                opciones: [{ valor: "fecha", texto: "Por fecha" }, { valor: "nombre", texto: "Por nombre" }, { valor: "dif", texto: "Por dificultad" }]
                                valor: v
                                onElegido: x => v = x
                            }
                        }
                        Muestra {
                            nombre: "Selector recto"
                            Selector {
                                listaRecta: true
                                property string v: "fecha"
                                anchoValor: 190
                                opciones: [{ valor: "fecha", texto: "Por fecha" }, { valor: "nombre", texto: "Por nombre" }, { valor: "dif", texto: "Por dificultad" }]
                                valor: v
                                onElegido: x => v = x
                            }
                        }
                        Muestra {
                            nombre: "Selector tarjeta"
                            Selector {
                                Layout.fillWidth: true
                                listaRecta: true
                                property string v: "fecha"
                                etiqueta: "Ordenar"; anchoValor: 200
                                opciones: [{ valor: "fecha", texto: "Por fecha" }, { valor: "nombre", texto: "Por nombre" }, { valor: "dif", texto: "Por dificultad" }]
                                valor: v
                                onElegido: x => v = x
                            }
                        }
                        Muestra { nombre: "Buscador"; Buscador { Layout.fillWidth: true; pista: "escribe algo…"; detalle: "14.050 resultados" } }
                        Muestra {
                            nombre: "Opción"
                            nota: "El icono va en un Hexágono"
                            Opcion { elegida: true; onPulsada: elegida = !elegida; icono: "󰋋"; codigo: "USB"; texto: "Clic para elegir"; detalle: "Lleva icono, código y descripción"; tono: Tema.lima }
                        }
                        Muestra {
                            nombre: "Opción con nombre largo"
                            nota: "Letra chica y dos renglones"
                            Opcion { icono: "󰋋"; codigo: "USB"; texto: "CORSAIR HS60 HAPTIC Gaming Headset"; detalle: "En uso"; elegida: true; tono: Tema.azul; onPulsada: elegida = !elegida }
                        }
                        Muestra {
                            nombre: "Ficha"
                            Row {
                                spacing: 10
                                Repeater {
                                    model: [{ n: "inclinada", c: Tema.azul, k: Tema.inclinacion }, { n: "recta", c: Tema.amarillo, k: 0 }]
                                    Variante {
                                        id: mf
                                        required property var modelData
                                        nombre: modelData.n
                                        Ficha {
                                            id: ficha
                                            width: 84
                                            height: 52
                                            tono: mf.modelData.c
                                            inclinacion: mf.modelData.k
                                            elegida: true
                                            onPulsada: elegida = !elegida
                                            Column {
                                                anchors.centerIn: parent
                                                Texto { text: "GREAT"; tipo: "seccion"; tono: ficha.elegida ? ficha.tono : Tema.texto }
                                                Texto { text: "451"; tipo: "subtitulo"; tono: ficha.elegida ? ficha.tono : Tema.texto }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        Muestra {
                            nombre: "Enfoque"
                            nota: "Pulsa «Enfocar» y luego Tab: el marco blanco va saltando. Enter o Espacio lo pulsa."
                            Row {
                                spacing: 10
                                Boton { id: primeroTab; texto: "Enfocar"; onPulsado: primeroTab.forceActiveFocus(Qt.TabFocusReason) }
                                Chip { anchors.verticalCenter: parent.verticalCenter; texto: "Siguiente"; pulsable: true }
                                Interruptor { anchors.verticalCenter: parent.verticalCenter; activo: true; onCambiado: v => activo = v }
                            }
                        }
                    }

                    // ---- columna 3: valores
                    Columna {
                        ancho: lanzador.anchoColumna
                        titulo: "Valores"
                        icono: "󰘮"
                        tono: Tema.lima

                        // Predeterminado en 100 %, zona de peligro arriba y un nivel simulado.
                        Muestra {
                            nombre: "Deslizador píldora"
                            Deslizador { rueda: false;
                                id: desl
                                Layout.fillWidth: true
                                valor: 0.55
                                maximo: 1.5
                                peligro: 1
                                predeterminado: 1
                                onMovido: v => valor = v
                                Timer {
                                    interval: 1000; running: true; repeat: true
                                    onTriggered: desl.nivel = 0.15 + Math.random() * Math.random() * 0.8
                                }
                            }
                        }
                        Muestra { nombre: "Deslizador fino"; Deslizador { rueda: false; Layout.fillWidth: true; pildora: false; valor: 0.4; onMovido: v => valor = v } }
                        Muestra { nombre: "Deslizador silenciado"; Deslizador { rueda: false; Layout.fillWidth: true; valor: 0.4; apagado: true; onMovido: v => valor = v } }
                        Muestra {
                            nombre: "Rango"
                            Rango {
                                Layout.fillWidth: true
                                etiqueta: "Dificultad"
                                unidad: "estrellas"
                                desde: 5.1
                                hasta: 8.5
                                onMovido: (d, h) => { desde = d; hasta = h; }
                            }
                        }
                        Muestra {
                            nombre: "Ajuste"
                            Ajuste { rueda: false; Layout.rightMargin: 26; etiqueta: "Música"; valor: 0.72; predeterminado: 0.6; paso: 0.01; onMovido: v => valor = v }
                            Ajuste { rueda: false; Layout.rightMargin: 26; etiqueta: "Con peligro"; valor: 1.2; maximo: 1.5; peligro: 1; predeterminado: 1; paso: 0.05; textoValor: Math.round(valor * 100) + "%"; onMovido: v => valor = v }
                        }
                        Muestra {
                            nombre: "Ajuste recto"
                            AjusteRecto { rueda: false; Layout.rightMargin: 26; etiqueta: "Efectos"; valor: 0.72; predeterminado: 0.6; paso: 0.01; onMovido: v => valor = v }
                        }
                        Muestra {
                            nombre: "Grupo"
                            nota: "Cada renglón es FilaAjuste"
                            Grupo {
                                titulo: "Configuración visual"
                                FilaAjuste {
                                    id: g1; property real v: 0.6
                                    etiqueta: "Oscuridad del fondo"; debajo: true
                                    modificado: Math.abs(v - 0.7) > 0.001; onRestablecido: v = 0.7
                                    Deslizador { rueda: false; Layout.fillWidth: true; tono: Tema.amarillo; predeterminado: 0.7; mostrarPredeterminado: false; valor: g1.v; onMovido: x => g1.v = x }
                                }
                                FilaAjuste {
                                    id: g2; property bool v: false
                                    etiqueta: "Colores del mapa"
                                    modificado: !v; onRestablecido: v = true
                                    Interruptor { pildora: true; tono: Tema.amarillo; activo: g2.v; onCambiado: x => g2.v = x }
                                }
                            }
                        }
                        Muestra {
                            nombre: "Perilla"
                            nota: "Rueda; doble clic: 100 %"
                            Row {
                                spacing: 10
                                Perilla { tamano: 110; anchoEtiqueta: 110; etiqueta: "General"; icono: "󰕾"; valor: 0.51; predeterminado: 1; onMovido: v => valor = v; onPulsada: apagada = !apagada }
                                Perilla { tamano: 80; anchoEtiqueta: 90; etiqueta: "Música"; valor: 0.82; predeterminado: 1; onMovido: v => valor = v }
                            }
                        }
                        // Asomo: boton que sale por detras de lo que sea. Va como hijo de ese elemento.
                        Muestra {
                            nombre: "Asomo"
                            Row {
                                spacing: 16
                                Repeater {
                                    model: [{ n: "derecha", l: "derecha", i: "󰑓", raton: false }, { n: "izquierda", l: "izquierda", i: "󰅂", raton: false }, { n: "con el ratón", l: "derecha", i: "󰅖", raton: true }]
                                    Variante {
                                        id: ma
                                        required property var modelData
                                        nombre: modelData.n
                                        Item {
                                            width: 84      // cuerpo de 62 + 22 de lo que se asoma
                                            height: 34
                                            HoverHandler { id: sobreAsomo }
                                            Item {
                                                x: ma.modelData.l === "izquierda" ? 22 : 0
                                                width: 62
                                                height: parent.height
                                                Forma { anchors.fill: parent; radius: Tema.radioForma; color: Tema.superficie }
                                                Texto { id: toques; property int n: 0; anchors.centerIn: parent; text: n; tipo: "control" }
                                                Asomo { lado: ma.modelData.l; icono: ma.modelData.i; mostrar: !ma.modelData.raton || sobreAsomo.hovered; onPulsado: toques.n++ }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        // Entrada: hace aparecer deslizandose a lo que lleve dentro.
                        Muestra {
                            nombre: "Entrada"
                            Row {
                                id: filaEntradas
                                spacing: 14
                                Entrada { Variante { nombre: "derecha"; Boton { texto: "Uno" } } }
                                Entrada { Variante { nombre: "derecha"; Chip { texto: "Dos" } } }
                                Entrada { desde: "izquierda"; Variante { nombre: "izquierda"; Boton { texto: "Tres"; relieve: true } } }
                            }
                            Boton { texto: "Repetir"; onPulsado: { for (const e of filaEntradas.children) if (e.esEntrada) e.entrar(); } }
                        }
                        Muestra { nombre: "Campo"; Campo { etiqueta: "Etiqueta"; Chip { texto: "cualquier control" } } }
                    }

                    // ---- columna 4: listas, datos, texto, color y lo de la barra
                    Columna {
                        ancho: lanzador.anchoColumna
                        titulo: "Listas, datos y avisos"
                        icono: "󰉼"
                        tono: Tema.morado

                        Muestra {
                            nombre: "Notificación"
                            nota: "Clic la despliega o la pliega; la flecha va a la app; la X con anillo es el tiempo (la primera) y borra. Clic derecho: detalles."
                            Repeater {
                                id: notis
                                model: 2
                                Notificacion {
                                    required property int index
                                    Layout.fillWidth: true
                                    duracion: index === 0 ? 6000 : 0
                                    recibida: Date.now() - index * 7 * 60000
                                    aviso: [
                                        lanzador.avisoDe({ appName: "Telegram", summary: "Ana", body: "¿Vienes hoy a la cena? Llevo el postre.",
                                                           hasInlineReply: true, actions: [{ identifier: "leer", text: "Marcar leído", invoke: () => {} }] }),
                                        lanzador.avisoDe({ appName: "niri", summary: "Captura de pantalla", body: "Puedes pegar la imagen desde el portapapeles.",
                                                           appIcon: "file:///usr/share/grub/themes/starfield/starfield.png" })
                                    ][index]
                                }
                            }
                            Boton { texto: "Repetir"; onPulsado: { notis.model = 0; notis.model = 2; } }
                        }
                        Muestra {
                            nombre: "Notificación urgente"
                            nota: "En rojo; no se va sola"
                            Notificacion {
                                Layout.fillWidth: true
                                aviso: lanzador.avisoDe({ appName: "Sistema", summary: "Batería baja", body: "Queda 5 %. Conecta el cargador.", urgency: 2 })
                            }
                        }
                        Muestra {
                            nombre: "Cajón"
                            nota: "Las ventanitas de la barra (van en un Tablero): Rubros con Renglones y barras"
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: muestraCajon.height
                                color: Tema.fondoMedio
                                Cajon {
                                    id: muestraCajon
                                    ancho: parent.width
                                    property bool prendido: true
                                    property real volumen: 0.6
                                    Rubro {
                                        titulo: "Salida"; cuenta: 2; acciones: [{ texto: "Buscar", hacer: () => {} }]
                                        Renglon { icono: "󰓃"; texto: "Bocinas"; detalle: "En uso"; elegida: true }
                                        Renglon { icono: "󰂯"; texto: "Bluetooth"; interruptor: true; elegida: muestraCajon.prendido; onPulsada: muestraCajon.prendido = !muestraCajon.prendido }
                                        RenglonBarra { icono: "󰕾"; texto: "General"; predeterminado: 1; valor: muestraCajon.volumen; onMovido: v => muestraCajon.volumen = v }
                                    }
                                }
                            }
                        }
                        Muestra {
                            nombre: "Tramo en Cascada"
                            nota: "☰ pliega cada tramo"
                            Cascada {
                                id: cascada
                                Layout.fillWidth: true
                                Layout.leftMargin: 30
                                NumberAnimation { id: abreCascada; target: cascada; property: "abre"; from: 0; to: 1; duration: Movimiento.ms(520); easing.type: Easing.OutCubic }
                                Tramo {
                                    titulo: "Conexión"
                                    tono: Tema.lima
                                    Texto { text: "Cable conectado"; tipo: "etiqueta" }
                                    Texto { text: "192.168.1.10"; tipo: "detalle" }
                                }
                                Tramo {
                                    titulo: "Hotspot"
                                    tono: Tema.amarillo
                                    abierto: false
                                    Texto { text: "Apagado"; tipo: "etiqueta" }
                                }
                            }
                            Boton { texto: "Repetir"; onPulsado: { cascada.abre = 0; abreCascada.restart(); } }
                        }
                        Muestra {
                            nombre: "Tarjeta de grupo"
                            nota: "Clic"
                            TarjetaGrupo { Layout.fillWidth: true; titulo: "E"; cuantos: 3; onPulsada: abierta = !abierta }
                        }
                        Muestra {
                            nombre: "Cuña con Dato de cuña y Estadística"
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: 84
                                Cuna { x: -6; width: parent.width - 6; height: parent.height }
                                DatoCuna { x: 14; y: 8; icono: "󰼛"; texto: "9 veces" }
                                Row {
                                    x: 10
                                    y: 42
                                    spacing: 9
                                    Estadistica { width: 64; etiqueta: "Ventanas"; texto: "2"; parte: 0.4; tono: Tema.rosa }
                                    Estadistica { width: 64; etiqueta: "Procesos"; texto: "12"; parte: 0.7; tono: Tema.rosa }
                                }
                            }
                        }
                        Muestra {
                            nombre: "Fila de puesto"
                            nota: "La clasificación; mide 590 de ancho"
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: 28
                                clip: true
                                FilaPuesto {
                                    scale: parent.width / 610
                                    transformOrigin: Item.TopLeft
                                    puesto: "#1"; imagen: Quickshell.iconPath("kitty", true); nombre: "kitty"
                                    chapa: "Desarrollo"; tonoChapa: Tema.lima; hace: "3 h"
                                    titulo1: "VENTANAS"; dato1: "2"; bien1: true
                                    titulo2: "DEL TOTAL"; dato2: "26,5 %"; numero: "9"; rango: "S"
                                }
                            }
                        }
                        Muestra {
                            nombre: "Tarjeta con imagen · Subtarjeta"
                            nota: "Clic"
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: 78 + abre.valor
                                Resorte { id: abre; meta: ti.elegida ? 46 : 0 }
                                TarjetaImagen {
                                    id: ti
                                    x: 16
                                    width: parent.width - 16 - 14
                                    titulo: "kitty"
                                    subtitulo: "Terminal"
                                    imagen: Quickshell.iconPath("kitty", true)
                                    icono: imagen
                                    glifo: "󰆍"
                                    difuminar: true
                                    insignia: "Desarrollo"
                                    elementos: [{ tono: Tema.lima, texto: "Una ventana" }, { tono: Tema.lima, texto: "Otra" }]
                                    elegida: true
                                    onPulsada: elegida = !elegida
                                }
                                Subtarjeta {
                                    x: 30
                                    y: 84
                                    width: parent.width - x - 14
                                    visible: ti.elegida
                                    texto: "Ventana nueva"
                                    onPulsada: elegida = !elegida
                                }
                            }
                        }
                        Muestra {
                            nombre: "Datos"
                            nota: "Info · Dato · Medidor"
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 14
                                Info { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignBottom; etiqueta: "Creador"; valor: "conesaliiid" }
                                Dato { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignBottom; etiqueta: "Precisión"; valor: "8"; tono: Tema.rosa; fraccion: 0.8 }
                                Medidor { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignBottom; izquierda: "12,85%"; fraccion: 0.1285; tono: Tema.lima }
                            }
                        }
                        Muestra {
                            nombre: "Gráfica de barras"
                            BarraSegmentada { id: grafica; Layout.fillWidth: true; valores: [2, 1, 1, 3, 2, 5, 8, 14, 22, 40] }
                            Boton { texto: "Repetir"; onPulsado: grafica.repetir() }
                        }
                        Muestra {
                            nombre: "Histograma"
                            Histograma {
                                id: histo
                                Layout.fillWidth: true
                                implicitHeight: 60
                                datos: [[0,0],[1,0],[0,0],[2,6],[1,7],[0,4],[1,3],[0,2],[1,3],[2,4],[0,1],[3,9],[8,13],[5,10],[2,8],[1,2],[0,6],[1,3],[0,1],[0,2],[1,2],[0,3],[1,4],[2,6],[1,5],[0,2],[1,3],[0,1],[0,0],[0,1],[0,0],[0,0]]
                            }
                            Boton { texto: "Repetir"; onPulsado: histo.repetir() }
                        }
                        Muestra {
                            nombre: "Gráfica"
                            nota: "Historial chiquito, hasta dos series (la de la barra)"
                            Grafica {
                                implicitWidth: 160
                                implicitHeight: 40
                                series: [[0.2, 0.3, 0.25, 0.5, 0.45, 0.6, 0.4, 0.7], [0.1, 0.15, 0.1, 0.2, 0.3, 0.25, 0.2, 0.35]]
                                tonos: [Tema.lima, Tema.naranja]
                            }
                        }
                        Muestra {
                            nombre: "Contador"
                            nota: "Clic"
                            Item {
                                implicitWidth: cuenta.width
                                implicitHeight: cuenta.height
                                Contador { id: cuenta; texto: "1.284"; tipo: "titulo" }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { const n = 1000 + Math.floor(Math.random() * 9000) + ""; cuenta.texto = n[0] + "." + n.slice(1); }
                                }
                            }
                        }
                        Muestra {
                            nombre: "Texto (tipos)"
                            Repeater {
                                model: ["titulo", "subtitulo", "opcion", "cuerpo", "control", "etiqueta", "detalle", "mini", "codigo"]
                                Texto { required property string modelData; Layout.fillWidth: true; text: modelData + " — Pantallas 1920 × 1080"; tipo: modelData; elide: Text.ElideRight }
                            }
                        }
                        Muestra {
                            nombre: "Color"
                            // Rejilla fija de 3: el ancho de una ficha no reacomoda renglones.
                            Grid {
                                columns: 3
                                spacing: 6
                                Repeater {
                                    model: ["acento", "azul", "lima", "amarillo", "naranja", "rojo", "rosa", "morado", "exito", "aviso", "peligro", "superficie", "superficie2", "fondoAlto", "fondoGrupo"]
                                    Ficha {
                                        required property string modelData
                                        width: 98
                                        height: 28
                                        pulsable: false
                                        elegida: true
                                        tono: Tema[modelData]
                                        Texto { anchors.centerIn: parent; text: modelData; tipo: "mini"; tono: Tema.texto }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            // Barrita de lado, si las columnas no caben.
            Item {
                visible: lado.contentWidth > lado.width + 1
                Layout.fillWidth: true
                implicitHeight: 5
                Rectangle { anchors.fill: parent; radius: 2.5; color: Tema.alfa(Tema.texto, 0.12) }
                Rectangle {
                    height: parent.height
                    radius: 2.5
                    width: Math.max(40, parent.width * lado.width / Math.max(1, lado.contentWidth))
                    x: (parent.width - width) * (recLado.maximo > 0 ? recLado.valor / recLado.maximo : 0)
                    color: Tema.alfa(Tema.texto, 0.6)
                }
            }
        }
    }
}
