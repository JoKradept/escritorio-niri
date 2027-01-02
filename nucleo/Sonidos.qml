pragma Singleton

import QtQuick
import Quickshell
import qs.nucleo

// Los sonidos de la interfaz: los de osu!, en los mismos momentos (nucleo/sonidos/, ver su LICENCIA).
// Perfiles (Super+O > Audio):  "mudo": nada   "suave": clics, paneles y avisos, mas bajito
//                                "osu": todo, tambien al pasar el raton, escribir y mover barras
// Cada sonido es un pw-cat que vive lo que dura: sin memoria fija. Va en crudo para poder variarle el tono
// cambiando la velocidad, como osu!. Los controles usan Suena y Teclas; lo demas llama a toca().
Singleton {
    id: sonidos

    readonly property string perfil: Preferencias.leer("sonidos.perfil", "suave")
    // Grabando se callan: saldrian en el video.
    readonly property bool callado: perfil === "mudo" || Paneles.grabando !== null
    // Cada tipo con su volumen, como en un telefono. La clave es la del ajuste: guarda la amplitud (0 a 100); `cuanto` y
    // `poner` van en la escala de Volumen.
    readonly property var tipos: [
        { clave: "sonidos.volumen", texto: "Interfaz", palabras: "clics paneles teclas efectos sound effects volume", icono: "󰍽", muestra: "default-select" },
        { clave: "sonidos.avisos", texto: "Notificaciones", palabras: "avisos notification volume", icono: "󰂚", muestra: "notification-default" },
        { clave: "sonidos.capturas", texto: "Capturas", palabras: "obturador cámara foto shutter volume", icono: "󰄀", muestra: "shutter" },
        { clave: "sonidos.alarmas", texto: "Alarmas", palabras: "temporizador despertador alarm timer volume", icono: "󰀠", muestra: "alarma" }
    ]
    readonly property var mudos: Preferencias.leer("sonidos.mudos", [])      // claves silenciadas: conservan su volumen
    function amplitud(clave) { return Preferencias.leer(clave, 40) / 100; }
    readonly property real fabrica: Volumen.deAmplitud(0.4)
    function cuanto(clave) { return Volumen.deAmplitud(amplitud(clave)); }
    function silenciar(clave, si) {
        const l = mudos.filter(m => m !== clave).concat(si ? [clave] : []);
        Preferencias.poner("sonidos.mudos", l.length ? l : undefined);
    }
    function poner(clave, v) {
        const n = Math.round(Volumen.amplitud(v) * 1000) / 10;
        Preferencias.poner(clave, Math.abs(n - 40) < 0.2 ? undefined : n);
        if (mudos.includes(clave)) silenciar(clave, false);
        const t = tipos.find(t => t.clave === clave);
        if (t) toca(t.muestra, 1, 150);
    }
    // Apagar y prender todos: al prender regresa el perfil que habia.
    function prender(si) {
        const antes = Preferencias.leer("sonidos.perfilAntes", "suave");
        Preferencias.ponerVarias(si ? { "sonidos.perfil": antes === "suave" ? undefined : antes, "sonidos.perfilAntes": undefined }
                                    : { "sonidos.perfil": "mudo", "sonidos.perfilAntes": perfil === "suave" ? undefined : perfil });
    }
    readonly property bool completo: perfil === "osu" && !callado
    readonly property string carpeta: Quickshell.shellPath("nucleo/sonidos/")
    property var ultima: ({})           // cuando sono cada uno: el mismo no se repite antes de `espera` ms

    function toca(nombre, tono, espera) {
        const clave = nombre.startsWith("notification") ? "sonidos.avisos" : nombre === "shutter" ? "sonidos.capturas" : nombre === "alarma" ? "sonidos.alarmas" : "sonidos.volumen";
        const v = amplitud(clave);
        // Una alarma suena aunque los sonidos esten apagados o se este grabando.
        if ((callado && nombre !== "alarma") || v <= 0 || mudos.includes(clave)) return;
        const ahora = Date.now();
        if (ahora - (ultima[nombre] ?? 0) < (espera ?? 20)) return;
        ultima[nombre] = ahora;
        Quickshell.execDetached(["timeout", "10", "pw-cat", "-p", "--raw", "--format", "s16", "--channels", "2", "--latency", "20ms",
            "--rate", "" + Math.round(44100 * (tono ?? 1)), "--volume", (v * (perfil === "osu" ? 1 : 0.6)).toFixed(3),
            "-P", "{ node.name=escritorio-sonidos application.name=Escritorio state.restore-props=false }", carpeta + nombre + ".raw"]);
    }
    // Las variaciones de tono son las de osu! (HoverSounds, HoverClickSounds, OsuSliderBar).
    function azar(v) { return 1 - v + Math.random() * 2 * v; }
    function pasar(tipo) { if (completo) toca((["button", "button-sidebar"].includes(tipo) ? tipo : "default") + "-hover", azar(0.02), 40); }
    function clic(tipo) { toca((tipo || "default") + "-select", azar(0.01)); }
    function interruptor(prendido) { toca(prendido ? "check-on" : "check-off"); }
    property real parteAntes: -1
    function mueve(parte) {
        if (!completo || Math.abs(parte - parteAntes) < 0.005) return;
        parteAntes = parte;
        toca("notch-tick", 0.99 + Math.random() * 0.02 + Math.max(0, Math.min(1, parte)) * 0.2, 40);
    }

    // Paneles de pantalla completa: al abrir suena el suyo, y al cerrar el de salida.
    property string antes: ""
    function panel(nombre) {
        return ["aplicaciones", "portapapeles", "hora"].includes(nombre) ? "overlay-big-pop" : nombre === "apagar" ? "dialog-pop" : "overlay-pop";
    }
    Connections {
        target: Paneles
        function onActivoChanged() {
            const a = Paneles.activo;
            if (a !== "" && a === Paneles.debajo) sonidos.toca(sonidos.panel(sonidos.antes) + "-out");
            else if (a !== "") sonidos.toca(a === "ajustes" ? "settings-pop-in" : sonidos.panel(a) + "-in");
            else if (sonidos.antes !== "") sonidos.toca(sonidos.panel(sonidos.antes) + "-out");
            sonidos.antes = a;
        }
    }
}
