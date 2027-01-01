import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Los avisos de una app en la lista: uno solo se ve tal cual; varios, apilados bajo el mas reciente, y un clic los
// abre. Borrar el de encima del monton los borra todos.
Item {
    id: monton

    property string app: ""
    property var avisos
    property bool asentado: false           // la lista ya abrio: lo nuevo entra con animacion
    readonly property var suyas: avisos.grupos.find(g => g.app === app)?.avisos ?? []
    readonly property bool varios: suyas.length > 1
    property bool abierto: false
    onVariosChanged: if (!varios) abierto = false
    signal abrio

    Resorte { id: abre; meta: monton.abierto ? 1 : 0; dura: 400 }

    // Irse: las tarjetas se desvanecen una tras otra y los de abajo cierran el hueco.
    property bool yendo: false
    Resorte { id: hueco; inicio: monton.asentado ? 0 : 1; meta: monton.yendo ? 0 : 1; dura: 600 }
    Timer { id: cerrarHueco; onTriggered: monton.yendo = true }
    // Si llego otra mientras se iba, el monton sigue aqui despues de borrar: regresa.
    Timer { id: volver; onTriggered: monton.yendo = false }
    // Regresa en cuantos ms ya no se ve nada.
    function despedir(ms) {
        const n = abierto ? Math.min(tarjetas.count, 7) : 1;
        for (let i = 0; i < tarjetas.count; i++) tarjetas.itemAt(i)?.nota.despedir(ms + Math.min(i, n) * 35);
        cerrarHueco.interval = ms + n * 35 + 120;
        cerrarHueco.restart();
        volver.interval = cerrarHueco.interval + 700;
        volver.restart();
        return cerrarHueco.interval + 420;
    }
    function borrar() { avisos.cerrarTras(suyas, despedir(0)); }

    Layout.fillWidth: true
    readonly property real lugar: Math.max(0, Math.min(1, hueco.valor))
    implicitHeight: (columna.implicitHeight + 10) * lugar
    opacity: lugar

    ColumnLayout {
        id: columna
        width: parent.width
        spacing: 0
        Item {
            visible: abre.valor > 0.004
            Layout.fillWidth: true
            implicitHeight: 32 * Math.max(0, abre.valor)
            opacity: Math.max(0, Math.min(1, abre.valor))
            clip: true
            Letra { anchors.verticalCenter: parent.verticalCenter; width: parent.width - botones.width - 12; text: monton.app; osu: 16; peso: Font.Bold; elide: Text.ElideRight }
            Row {
                id: botones
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                AccionTarjeta { implicitHeight: 24; texto: "Juntar"; onPulsado: monton.abierto = false }
                AccionTarjeta { implicitHeight: 24; texto: "Borrar"; onPulsado: monton.borrar() }
            }
        }
        Repeater {
            id: tarjetas
            // ScriptModel: solo se crea o se quita lo que cambio; lo demas sigue igual.
            model: ScriptModel { values: monton.suyas }
            Item {
                id: puesto
                required property var modelData
                required property int index
                property alias nota: nota
                readonly property real parte: index === 0 ? 1 : Math.max(0, Math.min(1, abre.valor))
                Layout.fillWidth: true
                visible: parte > 0.004
                implicitHeight: (nota.implicitHeight + (index === 0 ? 0 : 6)) * parte
                opacity: parte
                clip: parte < 1
                Notificacion {
                    id: nota
                    y: puesto.index === 0 ? 0 : 6
                    width: parent.width
                    entra: monton.asentado
                    aviso: puesto.modelData
                    recibida: monton.avisos.recibidas[puesto.modelData.id] ?? 0
                    cuantas: puesto.index === 0 && !monton.abierto ? monton.suyas.length : 1
                    alPulsar: cuantas > 1 ? () => monton.abierto = true : null
                    onAbrio: monton.abrio()
                    // La ultima de su app se lleva el monton.
                    onCerrar: if (!monton.abierto) monton.borrar(); else monton.avisos.cerrar(puesto.modelData)
                    onSilenciar: app => monton.avisos.silenciar(app)
                }
            }
        }
        // Las orillas de las de abajo.
        Repeater {
            model: Math.min(2, monton.suyas.length - 1)
            Rectangle {
                required property int index
                Layout.fillWidth: true
                Layout.leftMargin: 10 * (index + 1)
                Layout.rightMargin: 10 * (index + 1)
                implicitHeight: 5 * Math.max(0, 1 - abre.valor)
                bottomLeftRadius: 6
                bottomRightRadius: 6
                color: index === 0 ? Tema.barra.borde : Tema.barra.superficie2
            }
        }
    }
}
