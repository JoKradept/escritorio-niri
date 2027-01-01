import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo
import "ventanas.js" as V
import "atajos.js" as A

// Espacios, bordes, sombras y foco de las ventanas (niri), y la lista de atajos.
Scope {
    id: ajustes

    readonly property var fab: V.fabrica(NiriAjustes.valores)
    function valor(k) { return Preferencias.leer("ventanas." + k, fab[k]); }
    function poner(k, v) { Preferencias.poner("ventanas." + k, v === fab[k] ? undefined : v); }

    // El KDL se rehace cuando cambia algo de "ventanas.*" (un control, o importar ajustes); al arrancar no.
    readonly property var cambios: {
        const c = {};
        for (const k in Preferencias.valores) if (k.indexOf("ventanas.") === 0) c[k.slice(9)] = Preferencias.valores[k];
        return c;
    }
    property string escrito: ""
    property bool pendiente: false
    function escribir() {
        // Sin tu configuracion leida no hay de donde completar struts ni bordes.
        if (!NiriAjustes.leido) { pendiente = true; NiriAjustes.releer(); return; }
        pendiente = false;
        NiriAjustes.escribir("ventanas", V.kdl(cambios, NiriAjustes.valores));
    }
    onCambiosChanged: {
        const s = JSON.stringify(cambios);
        if (!listo || s === escrito) return;
        escrito = s;
        escribir();
    }
    Connections { target: NiriAjustes; function onLeidoChanged() { if (ajustes.pendiente) ajustes.escribir(); } }

    property bool listo: false
    // Preferencias termina de cargar despues de nosotros: eso no cuenta como cambio.
    Timer { interval: 800; running: true; onTriggered: { ajustes.escrito = JSON.stringify(ajustes.cambios); ajustes.listo = true; } }
    Component.onCompleted: {
        Secciones.registrar("ventanas", 10, bloque, "ventanas", "Ventanas", "󰖲");
        Secciones.registrar("atajos", 10, bloqueAtajos, "ayuda", "Atajos", "󰌌");
    }
    Component.onDestruction: { Secciones.quitar("ventanas"); Secciones.quitar("atajos"); }

    // Controles atados a una clave de "ventanas.".
    component Barra: Ajuste {
        property string clave
        property string unidad: " px"
        property bool disponible: true
        Layout.fillWidth: true
        paso: 1
        
        valor: ajustes.valor(clave)
        predeterminado: ajustes.fab[clave]
        textoValor: Math.round(valor * 10) / 10 + unidad
        onMovido: v => ajustes.poner(clave, Math.round(v))
    }
    component Si: AjusteInterruptor {
        property string clave
        property bool disponible: true
        activo: ajustes.valor(clave)
        predeterminado: ajustes.fab[clave]
        onCambiado: v => ajustes.poner(clave, v)
    }
    // Las que niri no deja apagar desde un archivo incluido: si vienen de config.kdl, quedan fijas.
    component SoloPrender: Si {
        habilitado: !ajustes.fab[clave]
        activo: ajustes.fab[clave] || ajustes.valor(clave)
        detalle: habilitado ? "" : "Lo prende tu config.kdl y niri no deja apagarlo desde aquí. Bórralo ahí para usar este interruptor."
    }
    component Lista: Selector {
        property string clave
        property bool disponible: true
        Layout.fillWidth: true
        Layout.bottomMargin: empuje
        listaRecta: true
        valor: ajustes.valor(clave)
        predeterminado: ajustes.fab[clave]
        onElegido: v => ajustes.poner(clave, v)
    }
    // Si tu config.kdl trae un valor que no esta en la lista, se agrega como una opcion mas.
    function con(opciones, k) {
        return opciones.some(o => o.valor === fab[k]) ? opciones : opciones.concat([{ valor: fab[k], texto: "La de tu configuración" }]);
    }

    Component {
        id: bloque
        Bloque {
            Apartado {
                titulo: "Ventanas"
                icono: "󰖲"
                Barra { clave: "espacio"; etiqueta: "Espacio entre ventanas"; maximo: 64; palabras: "gaps hueco separacion margen" }
                Lista {
                    clave: "ancho"
                    etiqueta: "Ancho de una ventana nueva"
                    palabras: "default column width tamaño inicial columna"
                    opciones: ajustes.con([{ valor: 0.33333, texto: "Un tercio" }, { valor: 0.5, texto: "La mitad" }, { valor: 0.66667, texto: "Dos tercios" }, { valor: 1, texto: "Completa" }], "ancho")
                }
                Lista {
                    clave: "centrar"
                    etiqueta: "Centrar la ventana enfocada"
                    palabras: "center focused column"
                    opciones: [{ valor: "never", texto: "Nunca" }, { valor: "on-overflow", texto: "Solo si no cabe" }, { valor: "always", texto: "Siempre" }]
                }
                Si { clave: "unica"; etiqueta: "Centrar la ventana si está sola"; palabras: "center single column" }
                Subtitulo { text: "Márgenes de la pantalla" }
                Barra { clave: "izquierda"; etiqueta: "Margen izquierdo"; minimo: Math.min(0, ajustes.fab.izquierda); maximo: 200; palabras: "struts borde pantalla left" }
                Barra { clave: "derecha"; etiqueta: "Margen derecho"; minimo: Math.min(0, ajustes.fab.derecha); maximo: 200; palabras: "struts borde pantalla right" }
                Barra { clave: "arriba"; etiqueta: "Margen de arriba"; minimo: Math.min(0, ajustes.fab.arriba); maximo: 200; palabras: "struts borde pantalla top" }
                Barra { clave: "abajo"; etiqueta: "Margen de abajo"; minimo: Math.min(0, ajustes.fab.abajo); maximo: 200; palabras: "struts borde pantalla bottom" }
            }
            Apartado {
                parte: true
                titulo: "Bordes y sombras"
                icono: "󰢡"
                Si { clave: "anillo"; etiqueta: "Anillo en la ventana enfocada"; palabras: "focus ring foco contorno" }
                Barra { clave: "anilloAncho"; etiqueta: "Grosor del anillo"; disponible: ajustes.valor("anillo"); minimo: 1; maximo: 16; palabras: "focus ring width" }
                Si { clave: "borde"; etiqueta: "Borde en todas las ventanas"; palabras: "border contorno marco" }
                Barra { clave: "bordeAncho"; etiqueta: "Grosor del borde"; disponible: ajustes.valor("borde"); minimo: 1; maximo: 16; palabras: "border width" }
                Si { clave: "sombra"; etiqueta: "Sombra de las ventanas"; palabras: "shadow brillo" }
                Barra { clave: "sombraSuave"; etiqueta: "Difuminado de sombra"; disponible: ajustes.valor("sombra"); maximo: 80; palabras: "shadow softness blur" }
                Barra { clave: "sombraTamano"; etiqueta: "Tamaño de la sombra"; disponible: ajustes.valor("sombra"); maximo: 30; palabras: "shadow spread" }
                Barra { clave: "radio"; etiqueta: "Esquinas redondeadas"; maximo: 32; palabras: "corner radius rounded redondeo" }
                Barra { clave: "opacidad"; etiqueta: "Opacidad sin foco"; minimo: 50; maximo: 100; unidad: "%"; palabras: "opacity transparencia inactivas ventanas" }
            }
            Apartado {
                parte: true
                titulo: "Foco y espacios"
                icono: "󰆾"
                SoloPrender { clave: "sigue"; etiqueta: "El foco sigue al ratón"; palabras: "focus follows mouse sloppy puntero" }
                Lista {
                    clave: "limite"
                    etiqueta: "Si la ventana queda fuera de vista"
                    disponible: ajustes.fab.sigue || ajustes.valor("sigue")
                    palabras: "max scroll amount desplazamiento foco raton"
                    opciones: ajustes.con([{ valor: 0, texto: "No enfocarla" }, { valor: 25, texto: "Mover hasta un cuarto" }, { valor: 50, texto: "Mover hasta media pantalla" }, { valor: -1, texto: "Enfocarla siempre" }], "limite")
                }
                SoloPrender { clave: "salta"; etiqueta: "El ratón salta a la ventana enfocada"; palabras: "warp mouse to focus puntero cursor" }
                Si { clave: "regresa"; etiqueta: "Repetir Super + número regresa"; palabras: "workspace auto back and forth espacio anterior" }
                Si { clave: "vacio"; etiqueta: "Espacio vacío arriba del primero"; palabras: "empty workspace above first" }
                Lista {
                    clave: "esquina"
                    etiqueta: "Esquina de la vista general"
                    palabras: "hot corners esquina activa caliente overview"
                    opciones: ajustes.con([{ valor: "no", texto: "Ninguna" }, { valor: "top-left", texto: "Arriba a la izquierda" }, { valor: "top-right", texto: "Arriba a la derecha" }, { valor: "bottom-left", texto: "Abajo a la izquierda" }, { valor: "bottom-right", texto: "Abajo a la derecha" }], "esquina")
                }
                Barra { clave: "zoom"; etiqueta: "Zoom de vista general"; minimo: 10; maximo: 75; unidad: "%"; palabras: "overview zoom miniaturas tamaño" }
                Si { clave: "pegar"; etiqueta: "Pegar con el clic medio"; palabras: "primary selection portapapeles middle click"; detalle: "Vale para las apps que abras después." }
                Si { clave: "ayuda"; etiqueta: "Ayuda de atajos al arrancar"; palabras: "hotkey overlay skip at startup inicio" }
                Subtitulo { text: "Pestañas" }
                Lista {
                    clave: "pestanas"
                    etiqueta: "Las columnas nuevas"
                    palabras: "pestañas tabs tabbed default column display"
                    opciones: [{ valor: "normal", texto: "Apilan las ventanas" }, { valor: "tabbed", texto: "Usan pestañas" }]
                }
                Lista {
                    clave: "lado"
                    etiqueta: "Dónde van las pestañas"
                    palabras: "tab indicator position"
                    opciones: [{ valor: "left", texto: "A la izquierda" }, { valor: "right", texto: "A la derecha" }, { valor: "top", texto: "Arriba" }, { valor: "bottom", texto: "Abajo" }]
                }
                Si { clave: "unaSola"; etiqueta: "Sin pestaña si hay una sola ventana"; palabras: "hide when single tab" }
            }
        }
    }

    Component {
        id: bloqueAtajos
        Bloque {
            id: suyo
            Apartado {
                id: apartado
                titulo: "Atajos"
                icono: "󰌌"
                // Son muchas filas: se arman al llegar a la seccion o al buscar, no al abrir los ajustes.
                property bool armar: false
                readonly property var filas: A.filas(NiriAjustes.atajos)
                readonly property bool llego: resaltado || busca !== "" || Secciones.destino === "atajos"
                onLlegoChanged: if (llego) armar = true
                Component.onCompleted: if (llego) armar = true

                AjusteBoton {
                    etiqueta: "Archivo de los atajos"
                    palabras: "atajos teclas shortcuts keybinds editar config.kdl"
                    detalle: "Para cambiar unas teclas, haz clic en ellas aquí abajo. Para agregar o quitar atajos, edita config.kdl."
                    texto: "Abrir"
                    onPulsado: Paneles.lanzar(["xdg-open", (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/niri/config.kdl"])
                }
                // Guarda el sitio de las filas para que el indice lleve bien a la seccion.
                Item { visible: !apartado.armar; Layout.preferredHeight: apartado.filas.length * 46 }
                Repeater {
                    model: apartado.armar ? apartado.filas.length : 0
                    ColumnLayout {
                        id: renglon
                        required property int index
                        readonly property var dato: apartado.filas[index]
                        // Lo que mira el buscador: el grupo se queda si se queda su atajo.
                        readonly property string etiqueta: dato.texto
                        readonly property string palabras: dato.palabras
                        Layout.fillWidth: true
                        spacing: 10
                        Subtitulo {
                            visible: apartado.busca === "" && (renglon.index === 0 || apartado.filas[renglon.index - 1].grupo !== renglon.dato.grupo)
                            text: renglon.dato.grupo
                        }
                        FilaAtajo { etiqueta: renglon.dato.texto; combos: renglon.dato.combos; crudas: renglon.dato.crudas }
                    }
                }
            }
        }
    }
}
