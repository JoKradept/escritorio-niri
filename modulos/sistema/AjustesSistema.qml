import QtQuick
import Quickshell

// Apps predeterminadas, inicio automático, hora, idioma, almacenamiento, respaldo de los ajustes, firewall y datos del equipo.
// Cada parte pone su bloque en los ajustes y solo lee cuando se abren.
Scope {
    Predeterminadas {}
    AlIniciar {}
    FechaHora {}
    Almacenamiento {}
    Respaldo {}
    Firewall {}
    Acerca {}
}
