import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Ventanita del telefono: bateria, mandarle archivos, ver los suyos y su pantalla. Los tres puntos: montar y desemparejar.
Cajon {
    id: panel
    seccion: "telefono"

    property var tel
    signal cerrar
    readonly property var a: tel.actual
    readonly property bool listo: tel.conectado
    property bool menu: false

    Renglon {
        pulsable: false
        icono: "󰄜"
        elegida: panel.listo
        texto: panel.a?.nombre ?? "Ningún teléfono"
        detalle: !panel.a ? "Emparéjalo en sus ajustes" : !panel.listo ? "Sin conexión: revisa que esté en la misma red"
               : panel.a.carga < 0 ? "Conectado" : "Batería " + panel.a.carga + " %" + (panel.a.cargando ? " · cargando" : "")
        accesorios: BotonFila { visible: panel.a !== null; icono: "󰇙"; texto: panel.menu ? "Menos opciones" : "Más opciones"; onPulsado: panel.menu = !panel.menu }
    }
    Aparece {
        mostrar: panel.menu && panel.a !== null
        Renglon {
            enabled: panel.listo
            icono: panel.a?.montado ? "󰇪" : "󰋊"
            texto: panel.a?.montado ? "Desmontar su almacenamiento" : "Montar su almacenamiento"
            detalle: panel.a?.montado ? "Sus archivos dejan de verse en la laptop" : "Sus archivos se ven como una memoria USB"
            onPulsada: panel.tel.pedir(panel.a.montado ? "desmontar" : "montar")
        }
        Renglon {
            icono: "󰌸"
            texto: "Desemparejar"
            detalle: "Para usarlo otra vez hay que emparejarlo"
            confirmar: true
            pregunta: "Otro clic para desemparejar"
            onPulsada: { panel.tel.pedir("desemparejar"); panel.menu = false; }
        }
    }
    Renglon {
        enabled: panel.listo
        icono: "󰕒"
        texto: "Enviar archivo"
        detalle: panel.tel.dicho || "Elige uno o varios, o arrástralos a la barra"
        onPulsada: { panel.cerrar(); panel.tel.elegirEnvio(); }
    }
    Renglon {
        enabled: panel.listo
        icono: "󰉋"
        texto: "Ver sus archivos"
        detalle: panel.tel.abriendo ? "Abriendo…" : "Fotos, descargas…"
        onPulsada: panel.tel.archivos()
    }
    Renglon {
        icono: panel.tel.viendo ? "󰜺" : "󰄙"
        texto: panel.tel.viendo ? "Dejar de ver su pantalla" : "Ver su pantalla"
        detalle: panel.tel.viendo ? "Abierta en una ventana" : "En una ventana, y se puede usar"
        elegida: panel.tel.viendo
        onPulsada: panel.tel.verPantalla()
    }
    Aparece { mostrar: panel.tel.error !== ""; NotaCajon { text: panel.tel.error; tono: "#ffcc22" } }
    Aparece { mostrar: panel.tel.falta === "aceptar"; NotaCajon { text: "Acepta la depuración en la pantalla del teléfono y vuelve a intentarlo."; tono: "#ffcc22" } }
    Aparece {
        mostrar: panel.tel.falta === "conectar"
        NotaCajon { text: "Para ver su pantalla, prende «Opciones de desarrollador» en el teléfono. Luego conéctalo con el cable y prende «Depuración por USB». Sin cable: abre «Depuración inalámbrica», toca «Vincular con código» y escribe aquí el código." }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            CampoCajon { id: codigo; Layout.fillWidth: true; secreto: false; pista: "Código de 6 números"; onAceptado: unir.pulsado() }
            BotonCajon {
                id: unir
                texto: panel.tel.emparejando ? "Uniendo…" : "Vincular"
                enabled: /^\d{6}$/.test(codigo.texto) && !panel.tel.emparejando
                onPulsado: if (enabled) panel.tel.emparejarPantalla(codigo.texto)
            }
        }
    }
}
