import QtQuick
import qs.nucleo

// Ventanita de Opciones del pie: sale de su boton, hacia arriba. Tres vistas: lo de la aplicacion elegida, los
// perfiles de fondos y musica (clic: lo usa esta aplicacion) y uno de ellos para editarlo.
Item {
    id: caja
    property var dueno               // el Pie
    readonly property var app: dueno.v.app
    readonly property var datos: dueno.datos
    readonly property bool abierta: dueno.opciones && app
    property string vista: ""               // "", "perfiles" o el id del perfil que se edita
    readonly property var suyo: datos.perfilDe(app)
    readonly property var perfil: datos.perfiles.find(p => p.id === vista) ?? null
    property bool seguro: false             // borrar el perfil: el segundo clic
    onVistaChanged: seguro = false
    onAbiertaChanged: if (!abierta) { vista = ""; datos.editando = ""; } else if (datos.editando !== "") vista = datos.editando
    function hacer(que) { dueno.opciones = false; que(); dueno.v.enfocar(); }

    width: 250
    height: lista.height + 20
    Behavior on height { enabled: caja.abierta; NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutQuint } }
    y: -26 - height
    scale: 0.7 + 0.3 * sale.valor
    transformOrigin: Item.Bottom
    opacity: abierta ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(250); easing.type: Easing.OutQuint } }
    visible: opacity > 0.01
    Resorte { id: sale; meta: caja.abierta ? 1 : 0; rebote: meta > 0 ? 0.6 : 0; dura: 500 }
    Rectangle { anchors.fill: parent; radius: 10; color: Tema.fondo; border.width: 2; border.color: "#8c66ff" }
    MouseArea { anchors.fill: parent }

    Item {
        anchors.fill: parent
        anchors.margins: 2
        clip: true
        Column {
            id: lista
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 6

            Row {
                width: parent.width
                spacing: 6
                BotonChico { visible: caja.vista !== ""; icono: "󰅁"; ayuda: "Regresar"; activeFocusOnTab: false; onPulsado: { nombre.guardar(); caja.vista = caja.perfil ? "perfiles" : ""; caja.dueno.v.enfocar(); } }
                Letra {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - (caja.vista !== "" ? 30 : 0)
                    text: caja.perfil ? "Editar perfil" : caja.vista === "perfiles" ? "Perfil de " + (caja.app?.nombre ?? "") : caja.app?.nombre ?? ""
                    osu: 18
                    peso: Font.Bold
                    elide: Text.ElideRight
                }
            }

            // ---- la aplicacion
            Column {
                visible: caja.vista === ""
                width: parent.width
                spacing: 6
                FilaOpcion { icono: "󰋑"; texto: caja.app?.favorita ? "Quitar de favoritas" : "Agregar a favoritas"; onPulsada: caja.hacer(() => caja.datos.alternarFavorita(caja.app)) }
                FilaOpcion { icono: "󰸉"; texto: "Perfil: " + (caja.suyo?.nombre ?? "ninguno"); onPulsada: caja.vista = "perfiles" }
                FilaOpcion { icono: caja.app?.privada ? "󰈈" : "󰈉"; texto: caja.app?.privada ? "Mostrar al compartir" : "Ocultar al compartir"; onPulsada: caja.hacer(() => caja.datos.alternarPrivada(caja.app)) }
                FilaOpcion { visible: caja.app !== null && caja.datos.ventanas(caja.app).length > 0; icono: "󰅖"; texto: "Cerrar sus ventanas"; onPulsada: caja.hacer(() => caja.datos.ventanas(caja.app).forEach(x => x.close())) }
                FilaOpcion { icono: "󰦛"; texto: "Olvidar cuánto la uso"; tono: Tema.peligro; onPulsada: caja.hacer(() => caja.datos.olvidar(caja.app)) }
            }

            // ---- los perfiles
            Column {
                visible: caja.vista === "perfiles"
                width: parent.width
                spacing: 6
                FilaOpcion { icono: caja.suyo ? "󰄰" : "󰄬"; texto: "Ninguno"; onPulsada: caja.datos.usarPerfil(caja.app, "") }
                // shortcut: caben unos 15; con mas, esta lista tendria que desplazarse.
                Repeater {
                    model: caja.datos.perfiles
                    FilaOpcion {
                        required property var modelData
                        lapiz: true
                        icono: caja.suyo?.id === modelData.id ? "󰄬" : "󰄰"
                        texto: modelData.nombre
                        onPulsada: caja.datos.usarPerfil(caja.app, modelData.id)
                        onEditada: caja.vista = modelData.id
                    }
                }
                FilaOpcion { icono: "󰐕"; texto: "Nuevo perfil"; onPulsada: caja.vista = caja.datos.nuevoPerfil(caja.app) }
                Letra { visible: caja.suyo !== null && !caja.datos.conDisenos; width: parent.width; text: "Los perfiles están apagados en Super+O."; osu: 14; tono: Tema.textoSuave; wrapMode: Text.Wrap }
            }

            // ---- un perfil
            Column {
                visible: caja.perfil !== null
                width: parent.width
                spacing: 6
                Rectangle {
                    width: parent.width
                    height: 34
                    radius: 6
                    color: Tema.superficie
                    border.width: 2
                    border.color: nombre.activeFocus ? "#8c66ff" : Tema.alfa("#8c66ff", 0)
                    TextInput {
                        id: nombre
                        anchors.fill: parent
                        anchors.margins: 9
                        verticalAlignment: TextInput.AlignVCenter
                        maximumLength: 30
                        text: caja.perfil?.nombre ?? ""
                        color: Tema.texto
                        selectionColor: "#8c66ff"
                        selectByMouse: true
                        clip: true
                        font.family: Tema.fuente
                        font.pixelSize: Tema.letraOsu(16)
                        font.weight: Font.DemiBold
                        function guardar() {
                            const t = text.trim();
                            if (caja.perfil && t !== "" && t !== caja.perfil.nombre) caja.datos.cambiarPerfil(caja.perfil.id, { nombre: t });
                            text = Qt.binding(() => caja.perfil?.nombre ?? "");
                        }
                        // Lo que el campo no usa le llega al menu: con Enter abriria la aplicacion y con las flechas cambiaria de una a otra.
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { guardar(); caja.dueno.v.enfocar(); }
                            else if (![Qt.Key_Up, Qt.Key_Down, Qt.Key_Tab, Qt.Key_Backtab].includes(e.key)) return;
                            e.accepted = true;
                        }
                        onActiveFocusChanged: if (activeFocus) selectAll(); else guardar()
                        Keys.onEscapePressed: { text = caja.perfil?.nombre ?? ""; caja.dueno.v.enfocar(); }
                    }
                }
                FilaOpcion { icono: "󰋩"; texto: (caja.perfil?.fondos?.length ?? 0) > 0 ? "Cambiar fondos (" + caja.perfil.fondos.length + ")" : "Ponerle fondos"; onPulsada: caja.datos.pedirDiseno(caja.app, caja.vista, "fondos") }
                FilaOpcion { icono: "󰝚"; texto: caja.perfil?.cancion ? "Canción: " + caja.perfil.cancion.split("/").pop() : "Ponerle canción"; onPulsada: caja.datos.pedirDiseno(caja.app, caja.vista, "cancion") }
                FilaOpcion { visible: (caja.perfil?.cancion ?? "") !== ""; icono: "󰝛"; texto: "Quitar canción"; onPulsada: caja.datos.cambiarPerfil(caja.vista, { cancion: "" }) }
                FilaOpcion {
                    icono: "󰆴"
                    texto: caja.seguro ? "¿Borrarlo? Clic otra vez" : "Borrar perfil"
                    tono: Tema.peligro
                    onPulsada: if (caja.seguro) { const id = caja.vista; caja.vista = "perfiles"; caja.datos.borrarPerfil(id); } else caja.seguro = true
                }
                Letra { visible: text !== ""; width: parent.width; text: caja.datos.notaDiseno; osu: 14; tono: Tema.peligro; wrapMode: Text.Wrap }
            }
        }
    }
}
