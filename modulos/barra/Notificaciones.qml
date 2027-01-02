import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Lista de notificaciones, como la de osu!: pegada a la orilla derecha y de alto completo. Arriba, fijo, como
// avisan; luego las actualizaciones pendientes y los avisos (los de una misma app, juntos). Lo demas se cambia en los ajustes.
Cajon {
    id: panel
    seccion: "notificaciones"
    forma: "lateral"

    property var avisos
    property var act                        // Actualizaciones
    property bool verAct: false
    property bool compartiendo: false
    signal cerrar

    // Las apps en orden (la mas reciente primero), fijo mientras el panel esta abierto: si no, borrar
    // una notificacion podria cambiar los montones de lugar. Las apps nuevas van arriba.
    property var orden: []
    function ordenar() {
        const hay = avisos.grupos.map(g => g.app);
        const o = [...hay.filter(a => !orden.includes(a)), ...orden.filter(a => hay.includes(a))];
        if (o.join("\n") !== orden.join("\n")) orden = o;
    }
    Component.onCompleted: { ordenar(); act.repasar(); }
    Connections { target: panel.avisos; function onGruposChanged() { panel.ordenar(); } }
    property bool asentado: false           // ya abierto: los montones nuevos entran con animacion
    Timer { interval: 600; running: true; onTriggered: panel.asentado = true }
    function borrarTodas() {
        let ms = 0;
        for (let i = 0; i < montones.count; i++) ms = Math.max(ms, montones.itemAt(i)?.despedir(i * 60) ?? 0);
        avisos.cerrarTras(avisos.lista, ms);
    }

    cabeza: ColumnLayout {
        x: 16
        width: parent.width - 32
        spacing: 8
        Rubro {
            Layout.topMargin: 16
            titulo: "Notificaciones"
            plegable: false
            cuenta: panel.avisos.lista.length > 0 ? panel.avisos.lista.length : -1
            acciones: panel.avisos.lista.length > 0 ? [{ texto: "Borrar todas", hacer: () => panel.borrarTodas() }] : []
        }
        Franja {
            Layout.fillWidth: true
            opciones: [
                { valor: "normal", icono: "󰂚", texto: "Normal", ayuda: "Salen en la esquina" },
                { valor: "discreto", icono: "󰂠", texto: "Discreto", ayuda: "Una pestañita en la orilla con cuántas hay" },
                { valor: "nomolestar", icono: "󰂛", texto: "No molestar", ayuda: "Se guardan sin avisar" }
            ]
            valor: panel.avisos.modo
            onElegido: v => panel.avisos.ponerModo(v)
        }
        Aparece {
            mostrar: panel.compartiendo && !panel.avisos.privado
            NotaCajon { text: "Estás compartiendo tu pantalla y tus avisos se ven."; tono: "#ffcc22" }
        }
    }

    Aparece {
        mostrar: panel.act.quiere && panel.act.lista.length > 0
        Renglon {
            icono: "󰚰"
            texto: panel.act.lista.length === 1 ? "1 actualización" : panel.act.lista.length + " actualizaciones"
            detalle: panel.act.buscando ? "Buscando más…" : panel.act.reinicia ? "Alguna pide reiniciar" : "Programas del sistema"
            onPulsada: panel.verAct = !panel.verAct
            accesorios: BotonFila { icono: panel.verAct ? "󰅃" : "󰅀"; texto: panel.verAct ? "Esconder" : "Ver cuáles"; onPulsado: panel.verAct = !panel.verAct }
        }
        Aparece {
            mostrar: panel.verAct
            Repeater {
                model: panel.verAct ? panel.act.lista.slice(0, 60) : []
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.topMargin: 4
                    spacing: 0
                    Letra { Layout.fillWidth: true; text: modelData.n + (modelData.aur ? " · AUR" : ""); osu: 15; peso: Font.DemiBold; elide: Text.ElideRight }
                    Letra { Layout.fillWidth: true; text: modelData.de + " → " + modelData.a; osu: 13; tono: Tema.barra.textoSuave; elide: Text.ElideMiddle }
                    Letra { Layout.fillWidth: true; visible: text !== ""; text: modelData.nota; osu: 13; tono: Tema.amarillo; wrapMode: Text.Wrap }
                }
            }
            NotaCajon { visible: panel.act.lista.length > 60; Layout.leftMargin: 12; text: "Y " + (panel.act.lista.length - 60) + " más." }
        }
        BotonCajon { Layout.fillWidth: true; Layout.topMargin: 2; Layout.bottomMargin: 12; texto: "Actualizar en la terminal"; onPulsado: { panel.act.instalar(); panel.cerrar(); } }
    }

    Aparece {
        mostrar: panel.orden.length === 0
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: panel.act.lista.length > 0 ? 40 : 90
            spacing: 8
            Icono { Layout.alignment: Qt.AlignHCenter; text: "󰂚"; tam: "gigante"; tono: Tema.barra.textoTenue }
            Letra { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "No tienes avisos"; osu: 16; peso: Font.DemiBold; tono: Tema.barra.textoSuave }
        }
    }
    Repeater {
        id: montones
        // ScriptModel: solo se crea o se quita lo que cambio; lo demas sigue igual.
        model: ScriptModel { values: panel.orden }
        Monton {
            required property string modelData
            app: modelData
            avisos: panel.avisos
            asentado: panel.asentado
            onAbrio: panel.cerrar()
        }
    }
}
