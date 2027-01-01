import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Ventanita de notificaciones, como la de osu!: pegada a la orilla derecha y de alto completo. Arriba
// como avisan; debajo, un rubro por app con las suyas (de la mas reciente a la mas vieja).
Cajon {
    id: panel
    forma: "lateral"

    property var avisos
    property bool compartiendo: false

    // Las apps en orden (la mas reciente primero), fijo mientras el panel esta abierto: si no, borrar
    // una notificacion podria cambiar los rubros de lugar. Las apps nuevas van al final.
    property var orden: []
    function ordenar() {
        const hay = avisos.grupos.map(g => g.app);
        const o = [...orden.filter(a => hay.includes(a)), ...hay.filter(a => !orden.includes(a))];
        if (o.join("\n") !== orden.join("\n")) orden = o;
    }
    Component.onCompleted: ordenar()
    Connections { target: panel.avisos; function onGruposChanged() { panel.ordenar(); } }
    property bool asentado: false           // ya abierto: los rubros nuevos entran con animacion
    Timer { interval: 600; running: true; onTriggered: panel.asentado = true }
    function borrarTodas() {
        let ms = 0;
        for (let i = 0; i < rubros.count; i++) ms = Math.max(ms, rubros.itemAt(i)?.despedir(i * 60) ?? 0);
        avisos.cerrarTras(avisos.lista, ms);
    }

    Rubro {
        titulo: "Notificaciones"
        // Apagadas: no molestar (se guardan sin avisar).
        interruptor: true
        prendido: panel.avisos.modo !== "nomolestar"
        verbos: ["No molestar", "Activar", "No molestar"]
        onAlternado: panel.avisos.ponerModo(prendido ? "nomolestar" : panel.avisos.previo)
        cuenta: panel.avisos.lista.length
        acciones: panel.avisos.lista.length > 0 ? [{ texto: "Borrar todas", siempre: true, hacer: () => panel.borrarTodas() }] : []
        // Como avisan: dos botones pegados.
        Item {
            Layout.fillWidth: true
            implicitHeight: 34
            readonly property var modos: [
                { valor: "normal", icono: "󰂚", texto: "Normal", ayuda: "Salen en la esquina" },
                { valor: "discreto", icono: "󰂠", texto: "Discreto", ayuda: "Una pestañita en la orilla con cuántas hay" }
            ]
            id: tira
            Rectangle { anchors.fill: parent; radius: 5; color: Tema.panel.renglon }
            Row {
                anchors.fill: parent
                Repeater {
                    model: tira.modos
                    Item {
                        id: modo
                        required property var modelData
                        readonly property bool suyo: panel.avisos.modo === modelData.valor
                        readonly property real inclinacion: 0
                        width: tira.width / 2
                        height: tira.height
                        Rectangle {
                            anchors.fill: parent
                            radius: 5
                            color: modo.suyo ? Tema.panel.acento : Tema.alfa(Tema.texto, toca.containsMouse ? 0.08 : 0)
                            Behavior on color { Tinte {} }
                        }
                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Icono { anchors.verticalCenter: parent.verticalCenter; text: modo.modelData.icono; tam: "chico"; tono: letrero.tono }
                            Letra { id: letrero; anchors.verticalCenter: parent.verticalCenter; text: modo.modelData.texto; osu: 12; peso: Font.Bold; tono: modo.suyo ? Tema.panel.fondoAlto : Tema.panel.contenido }
                        }
                        MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.avisos.ponerModo(modo.modelData.valor) }
                        Globo { visible: toca.containsMouse; texto: modo.modelData.ayuda }
                        activeFocusOnTab: true
                        Keys.onPressed: e => Tema.tecla(e, modo, () => panel.avisos.ponerModo(modo.modelData.valor))
                        Enfoque {}
                    }
                }
            }
        }
        Renglon {
            icono: "󰍺"
            texto: "Ocultar al compartir"
            detalle: panel.compartiendo && !panel.avisos.privado ? "¡Se ven en lo que compartes!" : "No salen al grabar o compartir"
            interruptor: true
            elegida: panel.avisos.privado
            onPulsada: panel.avisos.ponerPrivado(!panel.avisos.privado)
        }
    }
    Rubro {
        titulo: "Modo juego"
        interruptor: true
        prendido: Juego.activo
        verbos: ["Apagar", "Encender", "Apagado"]
        onAlternado: Juego.alternar()
        Renglon {
            icono: "󰊴"
            texto: Juego.hayJuego && Juego.app ? Juego.app : Juego.activo ? "Prendido a mano" : "Apagado"
            detalle: "Elige qué hace en Super+O"
            onPulsada: Secciones.abrir("juego")
        }
    }
    // Las apps silenciadas: pulsar le quita el silencio.
    Rubro {
        visible: panel.avisos.silenciadas.length > 0
        titulo: "Silenciadas"
        cuenta: panel.avisos.silenciadas.length
        Repeater {
            model: panel.avisos.silenciadas
            Renglon {
                required property string modelData
                icono: "󰂛"
                texto: modelData
                detalle: "Pulsa para que vuelva a salir"
                onPulsada: panel.avisos.quitarSilencio(modelData)
            }
        }
    }

    Repeater {
        id: rubros
        // ScriptModel: solo se crea o se quita lo que cambio; lo demas sigue igual.
        model: ScriptModel { values: panel.orden }
        Rubro {
            id: grupo
            required property string modelData      // la app
            readonly property var suyas: panel.avisos.grupos.find(g => g.app === modelData)?.avisos ?? []
            titulo: modelData
            clave: "app " + modelData     // que no choque con una seccion que se llame igual
            cuenta: suyas.length
            acciones: [{ texto: "Borrar", hacer: () => panel.avisos.cerrarTras(grupo.suyas, grupo.despedir(0)) }]

            // Irse: las tarjetas se desvanecen una tras otra y los de abajo cierran el hueco.
            property bool yendo: false
            lugar: hueco.valor
            Resorte { id: hueco; inicio: panel.asentado ? 0 : 1; meta: grupo.yendo ? 0 : 1; respuesta: 0.34; freno: 1 }
            Timer { id: cerrarHueco; onTriggered: grupo.yendo = true }
            // Si llego otra mientras se iba, el rubro sigue aqui despues de borrar: regresa.
            Timer { id: volver; onTriggered: grupo.yendo = false }
            // Regresa en cuantos ms ya no se ve nada.
            function despedir(ms) {
                const n = Math.min(tarjetas.count, 7);
                for (let i = 0; i < tarjetas.count; i++) tarjetas.itemAt(i)?.despedir(ms + Math.min(i, 7) * 35);
                cerrarHueco.interval = ms + n * 35 + 120;
                cerrarHueco.restart();
                volver.interval = cerrarHueco.interval + 700;
                volver.restart();
                return cerrarHueco.interval + 420;
            }
            Repeater {
                id: tarjetas
                model: ScriptModel { values: grupo.suyas }
                Notificacion {
                    // En el panel salen plegadas, menos las que el usuario haya abierto.
                    plegada: panel.avisos.plegadas[modelData.id] ?? true
                    onAlternada: si => panel.avisos.plegadas[modelData.id] = si
                    entra: panel.asentado
                    conApp: false                   // ya lo dice el rubro
                    required property var modelData
                    Layout.fillWidth: true
                    aviso: modelData
                    recibida: panel.avisos.recibidas[modelData.id] ?? 0
                    onCerrar: {
                        // La ultima de su app se lleva el rubro.
                        if (grupo.suyas.length === 1) panel.avisos.cerrarTras([modelData], grupo.despedir(0));
                        else panel.avisos.cerrar(modelData);
                    }
                    onSilenciar: app => panel.avisos.silenciar(app)
                }
            }
        }
    }
}
