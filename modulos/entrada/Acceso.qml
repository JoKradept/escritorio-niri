import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Lo que se ve al iniciar sesion, como el menu principal de osu!: el logo al centro; con un clic o
// al teclear se hace a un lado y sale la banda con la contrasena.
// No sabe quien revisa la contrasena: avisa con `enviar` y se le contesta con `fallo()`.
FocusScope {
    id: acceso

    property string usuario: ""
    property bool ocupado: false
    property bool yendose: false        // ya entro: todo se desvanece
    property bool abierto: false
    property string queja: ""
    property alias escrito: clave.texto  // shell.qml lo copia entre pantallas: todas muestran lo mismo
    signal enviar(string clave)
    signal orden(string cual)           // "suspend", "reboot", "poweroff"
    signal otroUsuario

    readonly property real u: Math.min(width / 1920, height / 1080)

    function fallo(motivo) {
        queja = motivo;
        clave.limpiar();
        clave.enfocar();
        golpe.empujar(1400);
    }
    function abrir(letra) {
        abierto = true;
        clave.enfocar();
        if (letra) clave.texto = letra;
    }
    function mandar() { if (clave.texto !== "" && !ocupado) { queja = ""; enviar(clave.texto); } }
    function escribir(t) { clave.texto = t; }

    focus: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) { abierto = false; queja = ""; clave.limpiar(); acceso.forceActiveFocus(); }
        else if (abierto) return;
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) abrir("");
        else if (e.text.length === 1 && e.text >= " " && e.text !== "\x7f") abrir(e.text);    // la primera letra no se pierde
        else return;
        e.accepted = true;
    }

    Resorte { id: abre; meta: acceso.abierto ? 1 : 0; respuesta: 0.34; freno: 0.78 }
    Resorte { id: golpe; meta: 0; respuesta: 0.16; freno: 0.28 }

    opacity: yendose ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(260) } }

    Rectangle {
        id: banda
        clip: true
        width: parent.width
        height: 210 * acceso.u * Math.max(0, abre.valor)
        visible: height > 1
        anchors.verticalCenter: parent.verticalCenter
        color: Tema.girar("#2e2b3a")
        Triangulos {
            anchors.fill: parent
            semilla: "banda"
            relleno: false
            cantidad: 40
            tono: Tema.alfa(Tema.girar("#8c66ff"), 0.28)
            mover: banda.visible
        }
    }

    // Pantallas angostas: la columna se angosta y, si no cabe a la derecha del logo, va al centro.
    readonly property real anchoColumna: Math.min(460, width - 48)
    readonly property real xColumna: width * 0.40 + anchoColumna + 24 <= width ? width * 0.40 : (width - anchoColumna) / 2
    ColumnLayout {
        x: acceso.xColumna + 60 * (1 - abre.valor) + golpe.valor
        width: acceso.anchoColumna
        anchors.verticalCenter: parent.verticalCenter
        opacity: Math.max(0, Math.min(1, abre.valor * 1.6 - 0.6))
        enabled: acceso.abierto
        spacing: 10
        Texto {
            Layout.leftMargin: 8
            text: "Hola, " + acceso.usuario
            tipo: "titulo"
            font.weight: Font.Bold
            MouseArea { anchors.fill: parent; onClicked: acceso.otroUsuario() }
        }
        CampoClave { id: clave; ocupado: acceso.ocupado; onAceptado: acceso.mandar() }
        BotonAncho {
            implicitHeight: 46
            tono: "#cc3378"
            texto: acceso.ocupado ? "Entrando…" : "Entrar"
            habilitado: clave.texto !== "" && !acceso.ocupado
            onPulsado: acceso.mandar()
        }
    }
    Nota {
        x: acceso.xColumna
        width: acceso.anchoColumna
        y: acceso.height / 2 + 105 * acceso.u + 18
        alerta: true
        mostrar: acceso.queja !== "" && acceso.abierto
        texto: acceso.queja
    }

    Logo {
        lado: (460 - 170 * abre.valor) * acceso.u
        x: acceso.width * (0.5 - 0.23 * abre.valor) - width / 2
        y: (acceso.height - height) / 2
        onPulsado: if (acceso.abierto) acceso.mandar(); else acceso.abrir("")
    }

    Reloj { x: parent.width - width - 28; y: 22; conFecha: false }
    Texto { x: 32; y: 34; text: new Date().toLocaleDateString(Qt.locale("es_MX"), "dddd d 'de' MMMM"); tipo: "subtitulo"; tono: Tema.textoSuave }

    RowLayout {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 32
        spacing: 12
        BotonAncho { Layout.fillWidth: false; implicitWidth: 150; texto: "Suspender"; tono: Tema.girar("#4a4560"); onPulsado: acceso.orden("suspend") }
        BotonAncho { Layout.fillWidth: false; implicitWidth: 150; texto: "Reiniciar"; tono: Tema.girar("#5933cc"); onPulsado: acceso.orden("reboot") }
        BotonAncho { Layout.fillWidth: false; implicitWidth: 150; texto: "Apagar"; tono: "#cc3378"; onPulsado: acceso.orden("poweroff") }
    }
}
