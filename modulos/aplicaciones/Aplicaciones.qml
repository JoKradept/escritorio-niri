import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.nucleo
import "util.js" as Util
import "cuentas.js" as Cuentas

// Menu de aplicaciones como la seleccion de canciones de osu!. Cada zona del juego es algo real:
//   Barra de tareas (o Cabecera): modulos y categorias   FichaApp: la elegida y los procesos del equipo
//   Filtros: buscar, rango de usos   Carrusel: aplicaciones y sus acciones   Pie: botones y abrir
// Por dentro todo va en unidades de osu! (810 de alto) y se agranda junto con `u`.
Lanzador {
    id: lanzador
    nombre: "aplicaciones"

    property var ventana: null
    Datos { id: datos }
    readonly property alias losDatos: datos      // `datos: datos` se leeria a si mismo
    AjustesAplicaciones { datos: lanzador.losDatos }

    // Solo para pruebas: lo mismo que el teclado, desde fuera.
    IpcHandler {
        target: "aplicaciones-prueba"
        function escribir(t: string): void { if (lanzador.ventana) lanzador.ventana.escribir(t); }
        function mover(n: int): void { if (lanzador.ventana) lanzador.ventana.mover(n); }
        function accion(n: int): void { if (lanzador.ventana) lanzador.ventana.moverAccion(n); }
        function lanzar(): void { if (lanzador.ventana) lanzador.ventana.abrir(); }
        function agrupar(v: string): void { if (lanzador.ventana) lanzador.ventana.agrupar = v; }
        function grupo(n: string): void { if (lanzador.ventana) lanzador.ventana.alternarGrupo(n); }
        function poner(que: string, v: string): void { if (lanzador.ventana) lanzador.ventana[que] = v; }
        function estado(): string { return lanzador.ventana ? lanzador.ventana.resumen() : "cerrado"; }
    }

    panel: Component {
        PanelWindow {
            id: ventana

            screen: lanzador.pantalla
            anchors { top: true; bottom: true; left: true; right: true }
            // La barra de tareas se queda arriba, en su franja; el menu ocupa lo demas.
            readonly property int franja: Paneles.hayBarra ? Tema.altoBarra(lanzador.pantalla) : 0
            margins.top: franja
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: saliendo || tapada ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            property bool saliendo: false       // lo pone Lanzador al cerrar
            // Con los ajustes encima se corre un poco (SIDE_OVERLAY_OFFSET_RATIO).
            readonly property bool tapada: Paneles.tapado("aplicaciones")
            onTapadaChanged: if (!tapada) enfocar()
            property real corre: tapada ? 28.5 * u : 0
            Behavior on corre { NumberAnimation { duration: Movimiento.ms(1000); easing.type: Easing.OutExpo } }
            mask: saliendo ? sinRaton : null
            Region { id: sinRaton }
            // Lo de atras, borroso como el fondo de la seleccion de canciones de osu!. Lo hace niri.
            BackgroundEffect.blurRegion: saliendo || Preferencias.leer("aplicaciones.difuminado", true) !== true ? null : completa
            Region { id: completa; width: ventana.width; height: ventana.height }
            // 0 = fuera, 1 = en su lugar. Las tarjetas entran por su cuenta; al cerrar se van juntas.
            Resorte {
                id: presencia
                inicio: 0
                meta: ventana.saliendo ? 0 : 1
                dura: ventana.saliendo ? 600 : 300
            }
            WlrLayershell.namespace: "escritorio-aplicaciones"

            // Desde el principio con lo guardado: si cambia despues, la lista se arma dos veces.
            property string orden: datos.guardado.orden
            property string agrupar: datos.guardado.agrupar
            property string categoria: ""
            property string elegida: ""         // clave de la aplicacion al centro
            property int accion: -1             // -1: la aplicacion; 0..: una de sus acciones
            property bool lista: false

            readonly property real u: (height + franja) / 810
            readonly property real anchoU: width / u
            readonly property real colIzq: Math.min(700, anchoU / 2)
            readonly property real colDer: Math.min(698, anchoU * 0.485)
            readonly property var modos: [{ v: "", i: "󰻂", t: "Todas" }].concat(categorias)
            function ponerCategoria(x) { categoria = x; enfocar(); }
            onModosChanged: Paneles.modos = modos
            onCategoriaChanged: Paneles.modo = categoria
            onSaliendoChanged: Paneles.bajoBarra = !saliendo
            Connections { target: Paneles; function onModoElegido(x) { ventana.ponerCategoria(x); } }
            property string coleccion: ""       // "", favoritas, abiertas, nuevas
            property bool conOcultas: Preferencias.leer("aplicaciones.ocultas", false) === true
            property real desde: 0              // cuantas veces se ha abierto
            property real hasta: Infinity
            readonly property int masUsos: datos.masUsos
            readonly property var categorias: datos.categoriasDe(conOcultas)
            function pasa(a) {
                return (conOcultas || !a.oculta) && a.usos >= desde && a.usos <= hasta
                    && (coleccion === "" || (coleccion === "favoritas" ? a.favorita : coleccion === "abiertas" ? datos.ventanas(a).length > 0 : a.usos === 0));
            }
            // La ficha conserva la ultima cuando no hay ninguna elegida (un grupo cerrado).
            property string claveVista: ""
            onElegidaChanged: if (elegida !== "" && elegida !== "=") claveVista = elegida
            readonly property var vista: datos.apps.find(a => a.id === claveVista) ?? null
            readonly property var niveles: [5.6, 6.9, 7.7, 3.4, 4.7, 2.2, 1.2]
            function tonoAccion(i) { return Tema.estrella(niveles[(i + 1) % niveles.length]); }
            function nombreAccion(i) { return i < 0 ? "Abrir" : vista?.acciones[i]?.name ?? ""; }
            function programa(a) {
                const c = [...a.entrada.command].filter(x => !x.includes("=") && !["env", "sh", "-c"].includes(x));
                return (c[0] ?? a.id).split("/").pop();
            }
            function enfocar() { filtros.enfocar(); }
            function cerrar() { lanzador.cerrar(); }
            function ponerOrden(x) { orden = x; datos.guardar({ orden: x }); enfocar(); }
            function ponerGrupo(x) { agrupar = x; datos.guardar({ agrupar: x }); enfocar(); }
            property string abierto: ""         // grupo desplegado (solo uno a la vez)
            property string foco: ""            // grupo al centro cuando no hay aplicacion elegida
            // `todas`: con los grupos desplegados. `filas`: lo que se ve.
            readonly property bool modoEmojis: filtros.texto.startsWith(":")
            // La cuenta va como un renglon mas, con clave "=", arriba de las aplicaciones.
            readonly property var cuenta: modoEmojis ? null : Cuentas.calcular(filtros.texto)
            readonly property var halladas: Util.filas(datos.apps, filtros.texto, orden, agrupar, categoria, pasa)
            readonly property var todas: cuenta ? [{ clave: "=", grupo: "", de: "", n: 0, app: null, cuenta: true }].concat(halladas) : halladas
            onCuentaChanged: if (cuenta && lista) Qt.callLater(() => elegir("="))
            readonly property var filas: todas.filter(f => f.de === "" || f.de === abierto)
            readonly property bool conGrupos: halladas.length > 0 && halladas[0].app === null
            readonly property int cuantas: todas.filter(f => f.app !== null).length
            readonly property int indice: filas.findIndex(f => f.clave === (elegida !== "" ? elegida : "grupo:" + foco))
            readonly property var app: elegida !== "" && indice >= 0 ? filas[indice].app : null

            // Donde va cada renglon. La elegida crece para que quepan sus acciones.
            readonly property var plano: {
                const pos = [], alto = [];
                let y = 0;
                filas.forEach((f, i) => {
                    // 54 el grupo, 72 la tarjeta, 45 cada accion y 3 entre ellas (BeatmapCarousel.SPACING).
                    const h = f.cuenta ? 72 : f.app === null ? 54 : 72 + (i === indice ? (f.app.acciones.length + 1) * 48 : 0);
                    pos.push(y); alto.push(h);
                    // GetSpacingBetweenPanels de osu!: las cerradas se enciman 3 px; un grupo y la elegida dejan 6.
                    const sig = filas[i + 1];
                    y += h + (!sig ? 0 : (f.app === null && !f.cuenta) !== (sig.app === null && !sig.cuenta) || i === indice || i + 1 === indice ? 6 : -3);
                });
                return { pos: pos, alto: alto, total: y };
            }

            Component.onCompleted: {
                lanzador.ventana = ventana;
                Paneles.modos = modos;
                Paneles.modo = categoria;
                Paneles.bajoBarra = true;
                datos.medir = true;
                orden = datos.guardado.orden;
                agrupar = datos.guardado.agrupar;
                primera();
                regresar();
                filtros.enfocar();
            }
            // Otro panel como este (el portapapeles) ya pudo tomar la barra: entonces no se le quita.
            Component.onDestruction: { datos.medir = false; if (lanzador.ventana === ventana) { lanzador.ventana = null; if (Paneles.activo === "" || Paneles.activo === "aplicaciones") Paneles.bajoBarra = false; } }

            // De elegir archivos para su diseño. Si eso fallo al instante, esta ventana ni alcanzo a cerrarse.
            function regresar() {
                if (datos.volverA === "") return;
                elegir(datos.volverA);
                datos.volverA = "";
                pie.opciones = true;
            }
            Connections { target: datos; function onVolverAChanged() { ventana.regresar(); } }

            function escribir(t) { filtros.texto = t; }
            function resumen() { return JSON.stringify({ n: cuantas, abierto: abierto, foco: foco, coleccion: coleccion, elegida: elegida, accion: accion, orden: orden, filas: filas.slice(0, 12).map(f => f.clave) }); }

            // La mejor segun el orden elegido, este en el grupo que este.
            function primera() {
                const mejor = cuenta ? todas[0] : Util.filas(datos.apps, filtros.texto, orden, "no", categoria, pasa)[0];
                elegir(mejor ? mejor.clave : "");
            }
            function elegir(clave) {
                const f = todas.find(x => x.clave === clave);
                abierto = f ? f.de : "";
                foco = abierto;
                accion = -1;        // antes que la elegida: la nueva puede tener menos acciones
                elegida = f ? clave : "";
                centrar();
            }
            property double ultimoGrupo: 0
            function alternarGrupo(nombre) {
                // Un doble clic no lo abre y lo vuelve a cerrar.
                if (Date.now() - ultimoGrupo < 400) return;
                ultimoGrupo = Date.now();
                if (abierto === nombre) { abierto = ""; elegida = ""; accion = -1; foco = nombre; centrar(); return; }
                const f = todas.find(x => x.de === nombre);
                if (f) elegir(f.clave);
            }
            // La lista cambio: conservar la elegida (y abrir su grupo) si sigue ahi.
            function acomodar() {
                if (elegida !== "" && todas.some(f => f.clave === elegida)) {
                    const de = todas.find(f => f.clave === elegida).de;
                    if (abierto !== de) { abierto = de; foco = de; }
                    centrar();
                } else if (elegida === "" && foco !== "" && todas.some(f => f.grupo === foco)) centrar();
                else primera();
            }
            function centrar() {
                if (indice < 0) return;
                // Lo que queda fijo es la accion elegida, como la dificultad en osu!.
                carrusel.centrar(plano.pos[indice] + (filas[indice].cuenta ? 36 : filas[indice].app === null ? 22 : 97 + (accion + 1) * 48));
            }
            // Recorre todas las aplicaciones: al pasar la orilla de un grupo abre el siguiente.
            function mover(n) {
                const paso = Math.sign(n);
                let i = todas.findIndex(f => f.clave === (elegida !== "" ? elegida : "grupo:" + foco)), faltan = Math.abs(n), ultima = -1;
                while (faltan > 0) {
                    i += paso;
                    if (i < 0 || i >= todas.length) break;
                    if (todas[i].app !== null || todas[i].cuenta) { ultima = i; faltan--; }
                }
                if (ultima >= 0) elegir(todas[ultima].clave);
            }
            function moverAccion(n) {
                if (!app) return;
                const cuantas = app.acciones.length + 1;
                accion = (accion + 1 + n + cuantas) % cuantas - 1;
                centrar();
            }
            // En las acciones igual que en las tarjetas: un clic la elige; en la ya elegida, abre.
            function tocarAccion(i) {
                if (segundoClic()) return;
                if (i === accion) { abrir(); return; }
                accion = i;
                centrar();
                ultimoClic = Date.now();
            }
            // Un clic elige y centra; doble clic, o un clic en la ya elegida, abre. Al centrarse la
            // tarjeta se va de debajo del raton: el segundo clic cuenta caiga donde caiga.
            property double ultimoClic: 0
            function segundoClic() {
                if (Date.now() - ultimoClic > 400) return false;
                abrir();
                return true;
            }
            function tocar(clave) {
                if (segundoClic()) return;
                accion = -1;
                if (clave === elegida) { abrir(); return; }
                elegir(clave);
                ultimoClic = Date.now();
            }
            property bool abriendo: false
            function copiar(t) {
                abriendo = true;
                Quickshell.execDetached(["wl-copy", "--", t]);
                lanzador.cerrar();
            }
            function copiarEmoji() {
                const e = emojis.item?.actual();
                if (!e || abriendo) return;
                const usos = datos.guardado.emojis ?? {};
                datos.guardar({ emojis: Object.assign({}, usos, { [e]: (usos[e] ?? 0) + 1 }) });
                copiar(e);
            }
            function abrir() {
                if (modoEmojis) { copiarEmoji(); return; }
                if (elegida === "=") { if (cuenta && !abriendo) copiar(cuenta.copia); return; }
                if (elegida === "" && foco !== "") { alternarGrupo(foco); return; }     // Enter en un grupo cerrado
                if (!app || abriendo) return;
                abriendo = true;
                datos.abrir(app, accion >= 0 ? app.acciones[accion] : null);
                lanzador.cerrar();
            }

            onTodasChanged: if (lista) Qt.callLater(acomodar)

            Item {
                id: escena
                anchors.fill: parent
                Loader {
                    anchors.fill: parent
                    active: datos.conDisenos
                    opacity: Math.max(0, Math.min(1, presencia.valor))
                    sourceComponent: FondoDiseno { diseno: datos.disenoDe(ventana.vista); saliendo: ventana.saliendo }
                }
                // ---- sin fondo propio (jk): se ve el escritorio, oscurecido para que se lea.
                Rectangle {
                    anchors.fill: parent
                    opacity: Math.max(0, Math.min(1, presencia.valor))
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Tema.velar(0.6, "aplicaciones.sombra") }
                        GradientStop { position: 0.5; color: Tema.velar(0.45, "aplicaciones.sombra") }
                        GradientStop { position: 1; color: Tema.velar(0.6, "aplicaciones.sombra") }
                    }
                    MouseArea { anchors.fill: parent; onClicked: if (!ventana.segundoClic()) { if (pie.opciones) pie.opciones = false; else lanzador.cerrar(); } }
                }

                FocusScope {
                    id: zona
                    width: ventana.anchoU
                    height: 810
                    y: ventana.franja > 0 ? -40 * ventana.u : 0
                    x: ventana.corre
                    scale: ventana.u
                    transformOrigin: Item.TopLeft
                    focus: true
                    opacity: ventana.saliendo ? Math.pow(Math.max(0, 1 - 2 * presencia.avance), 5) : 1      // 300 ms; las cunas siguen, 600

                    Keys.onPressed: e => {
                        const ctrl = e.modifiers & Qt.ControlModifier;
                        e.accepted = true;
                        if (e.key === Qt.Key_Escape) { if (pie.opciones) pie.opciones = false; else if (filtros.texto !== "") filtros.texto = ""; else lanzador.cerrar(); }
                        else if (ventana.modoEmojis && [Qt.Key_Down, Qt.Key_Up, Qt.Key_PageDown, Qt.Key_PageUp].includes(e.key))
                            emojis.item.mover((e.key === Qt.Key_Down || e.key === Qt.Key_PageDown ? 1 : -1) * emojis.item.columnas * (e.key === Qt.Key_Down || e.key === Qt.Key_Up ? 1 : 5));
                        else if (e.key === Qt.Key_Down || ctrl && e.key === Qt.Key_J) ventana.mover(1);
                        else if (e.key === Qt.Key_Up || ctrl && e.key === Qt.Key_K) ventana.mover(-1);
                        else if (e.key === Qt.Key_PageDown) ventana.mover(6);
                        else if (e.key === Qt.Key_PageUp) ventana.mover(-6);
                        else if (e.key === Qt.Key_Backtab) ventana.moverAccion(-1);
                        else if (e.key === Qt.Key_Tab) ventana.moverAccion(1);
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) ventana.abrir();
                        else if (e.key === Qt.Key_F1) ventana.coleccion = ventana.coleccion === "favoritas" ? "" : "favoritas";
                        else if (e.key === Qt.Key_F2) Paneles.abrir("apagar");
                        else if (e.key === Qt.Key_F3) pie.opciones = !pie.opciones;
                        else e.accepted = false;
                    }

                    Item {
                        anchors.fill: parent
                        transform: Translate { x: ventana.saliendo ? 150 * (1 - presencia.valor) : 0 }
                        Carrusel { id: carrusel; visible: !ventana.modoEmojis; v: ventana; datos: lanzador.losDatos; anchors.right: parent.right; width: ventana.colDer; height: 810 }
                        Filtros { id: filtros; teclas: [lados]; v: ventana; width: parent.width; onAceptado: ventana.abrir() }
                        // Izquierda y derecha las usaria el campo de texto: pasan antes por aqui.
                        Item {
                            id: lados
                            Keys.onPressed: e => {
                                const n = e.key === Qt.Key_Left ? -1 : e.key === Qt.Key_Right ? 1 : 0;
                                e.accepted = n !== 0 && ventana.modoEmojis;
                                if (e.accepted) emojis.item.mover(n);
                            }
                        }
                        Loader {
                            id: emojis
                            active: ventana.modoEmojis
                            x: parent.width - ventana.colDer + 20
                            y: 190
                            width: Math.min(600, ventana.colDer - 45)
                            sourceComponent: Emojis { texto: filtros.texto; datos: lanzador.losDatos; onElegido: ventana.copiarEmoji() }
                        }
                    }
                    FichaApp {
                        v: ventana
                        datos: lanzador.losDatos
                        width: parent.width / 2
                        height: 810
                        transform: Translate { x: ventana.saliendo ? -150 * (1 - presencia.valor) : 0 }
                    }
                    Pie { id: pie; v: ventana; datos: lanzador.losDatos; cerrar: () => lanzador.cerrar(); width: parent.width; y: 760 }
                    Loader {
                        active: !Paneles.hayBarra
                        width: parent.width
                        sourceComponent: Cabecera { v: ventana; cerrar: () => lanzador.cerrar() }
                    }
                }
            }
        }
    }
}
