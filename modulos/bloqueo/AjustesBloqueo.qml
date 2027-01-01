import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Lo que el bloqueo pone en los ajustes (Super+O). La pantalla de bloqueo (Escena.qml) lee lo mismo de Preferencias.
Scope {
    id: ajustes
    property bool fallo: false          // el vigilante de la tapa no arranca (lo pone Bloqueo)
    Component.onCompleted: Secciones.registrar("bloqueo", 20, bloque, "sistema", "Bloqueo", "󰌾")
    Component.onDestruction: Secciones.quitar("bloqueo")

    component Opcion: AjusteInterruptor {
        property string clave
        predeterminado: true
        activo: { const v = Preferencias.leer("bloqueo." + clave, predeterminado); return typeof v === "boolean" ? v : predeterminado; }
        onCambiado: v => Preferencias.poner("bloqueo." + clave, v === predeterminado ? undefined : v)
    }

    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Bloqueo"
                icono: "󰌾"
                AjusteBoton {
                    etiqueta: "Bloquear ahora"
                    palabras: "lock contraseña"
                    texto: "Bloquear"
                    onPulsado: Paneles.llamar("bloqueo", "bloquear")
                }
                Opcion {
                    clave: "alSuspender"
                    predeterminado: false
                    etiqueta: "Bloquear siempre al suspender"
                    detalle: "También al cerrar la tapa. El botón Suspender del menú de apagar ya bloquea."
                    palabras: "tapa lid dormir sleep contraseña laptop"
                }
                AjusteNota { visible: ajustes.fallo; alerta: true; text: "Ahora no se puede vigilar la suspensión: al cerrar la tapa no se bloquearía." }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Volver sin contraseña"
                    palabras: "gracia tiempo inactividad grace lock segundos"
                    opciones: [{ valor: 0, texto: "Nunca" }, { valor: 5, texto: "Los primeros 5 s" }, { valor: 10, texto: "Los primeros 10 s" }, { valor: 30, texto: "Los primeros 30 s" }]
                    predeterminado: 0
                    valor: Preferencias.leer("bloqueo.gracia", 0)
                    onElegido: v => Preferencias.poner("bloqueo.gracia", v === 0 ? undefined : v)
                }
                AjusteNota { text: "Solo si se bloqueó por no usar el equipo. Si lo bloqueas tú o se suspende, siempre la pide." }
                Opcion { clave: "reloj24"; predeterminado: false; etiqueta: "Reloj de 24 horas"; palabras: "hora clock formato 12" }
                Opcion { clave: "musica"; etiqueta: "Mostrar la música"; palabras: "cancion reproductor media player" }
                Selector {
                    Layout.fillWidth: true
                    Layout.bottomMargin: empuje
                    listaRecta: true
                    etiqueta: "Notificaciones"
                    palabras: "avisos privacidad notifications"
                    opciones: [
                        { valor: "app", texto: "De qué app son" },
                        { valor: "cuenta", texto: "Solo cuántas hay" },
                        { valor: "nada", texto: "No mostrarlas" }
                    ]
                    predeterminado: "app"
                    valor: Preferencias.leer("bloqueo.avisos", "app")
                    onElegido: v => Preferencias.poner("bloqueo.avisos", v === "app" ? undefined : v)
                }
                Opcion { clave: "botones"; etiqueta: "Suspender, reiniciar y apagar"; detalle: "Los botones junto a la contraseña."; palabras: "power botones energia" }
            }
        }
    }
}
