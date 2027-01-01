import qs.nucleo

// Una cosa que hace el modo juego, para prenderla o apagarla. Ver nucleo/Juego.qml.
AjusteInterruptor {
    required property string clave
    predeterminado: true
    activo: Preferencias.leer("juego." + clave, true)
    onCambiado: v => Preferencias.poner("juego." + clave, v ? undefined : false)
}
