import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Pide una contrasena (administrador, rbw, llavero) o solo una confirmacion.
Dialogo {
    id: dialogo
    required property var dueno
    readonly property var d: dueno.vista ?? ({})
    readonly property var flujo: dueno.flujo
    readonly property bool admin: d.tipo === "admin"
    readonly property bool pideClave: d.tipo !== "confirmar"
    property string queja: ""

    pantalla: dueno.pantalla
    saliendo: dueno.saliendo
    icono: admin ? "󰒃" : d.tipo === "confirmar" ? "󰋗" : "󰌾"
    // Se guardan al llegar: el flujo de polkit desaparece antes que la ventana.
    property string mensajeAdmin: ""
    property string accion: ""
    titulo: admin ? "Permiso de administrador" : (d.titulo || "Contraseña")
    texto: admin ? mensajeAdmin : (d.mensaje ?? "")
    detalle: admin ? accion : (d.detalle ?? "")
    si: d.continuar || (pideClave ? "Continuar" : "Aceptar")
    no: d.cancelar || "Cancelar"
    listo: !pideClave || (clave.texto !== "" && !clave.ocupado)

    function tomar() {
        queja = d.aviso ?? "";
        clave.limpiar();
        otra.limpiar();
        eleccion.activo = d.marcada === true;
        if (queja !== "") sacudir();
        clave.enfocar();
    }
    onDChanged: if (dueno.vista) tomar()
    Component.onCompleted: { leer(); tomar(); }

    function leer() { if (flujo) { mensajeAdmin = flujo.message; accion = flujo.actionId; } }
    onFlujoChanged: leer()
    Connections {
        target: dialogo.flujo
        function onAuthenticationFailed() {
            dialogo.queja = "Contraseña incorrecta. Inténtalo de nuevo.";
            clave.limpiar();
            clave.enfocar();
            dialogo.sacudir();
        }
        function onSupplementaryMessageChanged() { if (dialogo.flujo && dialogo.flujo.supplementaryMessage !== "") dialogo.queja = dialogo.flujo.supplementaryMessage; }
    }

    onCancelar: {
        if (flujo) flujo.cancelAuthenticationRequest();
        else dueno.responder({ ok: false });
    }
    onAceptar: {
        if (admin) {
            if (flujo && flujo.isResponseRequired) { queja = ""; flujo.submit(clave.texto); }
            return;
        }
        if (d.nueva && clave.texto !== otra.texto) { queja = "Las contraseñas no coinciden."; sacudir(); return; }
        dueno.responder({ ok: true, clave: pideClave ? clave.texto : "", marcada: eleccion.activo });
        clave.limpiar();
        otra.limpiar();
    }

    Nota { alerta: true; mostrar: dialogo.queja !== ""; texto: dialogo.queja }
    CampoClave {
        id: clave
        visible: dialogo.pideClave
        // PAM tambien puede pedir algo que se ve, como un codigo.
        secreto: !(dialogo.flujo && dialogo.flujo.responseVisible)
        ocupado: dialogo.admin && !dialogo.saliendo && dialogo.flujo !== null && !dialogo.flujo.isResponseRequired
        onAceptado: if (dialogo.listo) { if (dialogo.d.nueva && otra.texto === "") otra.enfocar(); else dialogo.aceptar(); }
    }
    CampoClave {
        id: otra
        visible: dialogo.d.nueva === true
        pista: "Repite la contraseña"
        onAceptado: if (dialogo.listo) dialogo.aceptar()
    }
    AjusteInterruptor {
        id: eleccion
        visible: (dialogo.d.eleccion ?? "") !== ""
        etiqueta: dialogo.d.eleccion ?? ""
        onCambiado: v => activo = v
    }
}
