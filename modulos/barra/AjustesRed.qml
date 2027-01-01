import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.nucleo

// Resumen de la red en los ajustes (Super+O). Las redes y las VPN se manejan en la ventanita de la barra.
Scope {
    id: ajustes

    property var barra
    property var con
    property var wifi

    Component.onCompleted: Secciones.registrar("red", 10, bloque, "red", "Red", "󰖩")
    Component.onDestruction: Secciones.quitar("red")

    readonly property string conexion: {
        const s = con.salida;
        if (!s) return con.avion ? "Modo avión" : "Sin conexión";
        if (s.tipo === "wifi") return "WiFi: " + (wifi.conectada?.nombre ?? s.nombre);
        return (s.tipo === "cable" ? "Cable: " : "VPN: ") + s.nombre;
    }
    FileView { id: equipo; path: "/etc/hostname"; blockLoading: true; printErrors: false }

    Component {
        id: bloque
        Bloque {
            Component.onCompleted: { ajustes.con.releerRed(); ajustes.wifi.releer(); }
            Apartado {
                titulo: "Red"
                icono: "󰖩"
                AjusteDato { etiqueta: "Conexión"; valor: ajustes.conexion; palabras: "internet network ethernet cable" }
                AjusteDato { etiqueta: "Dirección IP"; valor: ajustes.con.salida?.ip || "—"; palabras: "ip address" }
                AjusteDato {
                    property bool disponible: ajustes.con.hayWifi
                    etiqueta: "WiFi"
                    valor: !ajustes.wifi.encendido ? "Apagado" : ajustes.wifi.hotspotActivo ? "Compartiendo como hotspot"
                         : ajustes.wifi.conectada?.nombre ?? "Sin conectar"
                    palabras: "wireless inalambrico"
                }
                AjusteDato {
                    property bool disponible: ajustes.con.tailscale !== null
                    etiqueta: "Tailscale"
                    valor: ajustes.con.tailscale?.estado === "Running" ? "Prendido · " + ajustes.con.tailscale.ip : "Apagado"
                    palabras: "vpn"
                }
                AjusteDato {
                    property bool disponible: ajustes.con.hayWg || ajustes.con.vpn
                    etiqueta: "Túneles WireGuard"
                    valor: ajustes.con.vpns.map(v => v.nombre).join(", ") || "Ninguno prendido"
                    palabras: "vpn wg"
                }
                AjusteInterruptor {
                    property bool disponible: ajustes.con.hayAntenas
                    etiqueta: "Modo avión"
                    detalle: ajustes.con.avionFisico ? "Lo puso la tecla o el interruptor del equipo: se quita desde ahí" : "Apaga WiFi y Bluetooth"
                    palabras: "airplane flight mode rfkill"
                    activo: ajustes.con.avion
                    habilitado: !ajustes.con.cambiandoAvion && !ajustes.con.avionFisico
                    onCambiado: v => ajustes.con.ponerAvion(v, ajustes.wifi.encendido ? ajustes.wifi.rutaTarjeta : "")
                }
                AjusteNota { text: ajustes.con.errorAvion; visible: text !== ""; alerta: true }
                AjusteBoton {
                    etiqueta: "Redes y VPN"
                    detalle: "Conectarte, compartir la red y túneles"
                    palabras: "wifi hotspot wireguard tailscale internet conectar"
                    texto: "Abrir"
                    onPulsado: { Paneles.activo = ""; ajustes.barra.pedir("internet"); }
                }
                AjusteBoton {
                    etiqueta: "Bluetooth"
                    detalle: "Tus aparatos y emparejar nuevos"
                    palabras: "audífonos teléfono emparejar visible devices"
                    texto: "Abrir"
                    onPulsado: { Paneles.activo = ""; ajustes.barra.pedir("bluetooth"); }
                }
                AjusteDato { etiqueta: "Nombre del equipo"; valor: equipo.text().trim(); palabras: "hostname" }
            }
        }
    }
}
