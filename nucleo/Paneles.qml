pragma Singleton

import QtQuick
import Quickshell

// Que panel esta abierto. Solo uno a la vez: abrir otro cierra el anterior.
Singleton {
    property string activo: ""
    // El menu o el portapapeles cuando los ajustes se abren encima: se queda a la vista, sin teclado, y vuelve al cerrarlos.
    property string debajo: ""
    onActivoChanged: if (activo !== "ajustes" && activo !== debajo) debajo = ""
    function tapado(nombre) { return debajo === nombre && activo !== nombre; }
    function quitar(nombre) { if (activo === nombre) activo = debajo === nombre ? "" : debajo; else if (debajo === nombre) activo = ""; }
    // Pedir que se abra otro panel (p. ej. desde un boton): lo atiende su Lanzador.
    signal pedido(string nombre)
    function abrir(nombre) { pedido(nombre); }
    // Lo mismo que un atajo de niri, en esta misma instancia: Paneles.llamar("grabar", "alternar")
    function llamar(...que) { Canal.llamar(...que); }

    signal corto(string icono, string texto)        // aviso corto, abajo de la pantalla: lo ensena la barra

    // Abrir un programa. La UI reiniciada con otra escala la lleva en su entorno: los demas no deben heredarla.
    function lanzar(orden, carpeta) {
        Quickshell.execDetached({ command: orden, workingDirectory: carpeta ?? "", environment: { QT_SCALE_FACTOR: null, ESCRITORIO_ESCALA: null } });
    }

    // Un panel de pantalla completa puede dejar arriba la barra de tareas y prestarle sus modos (el menu
    // de aplicaciones, sus categorias). El panel pone `bajoBarra`, `modos` y `modo`; la barra, `hayBarra`.
    property bool hayBarra: false
    property bool bajoBarra: false
    property var modos: []              // [{ v: valor, i: icono, t: texto }]
    property string modo: ""
    signal modoElegido(string v)
    property double rodado: 0           // cuando se desplazo una lista por ultima vez: un control que llega bajo el raton no toma la rueda

    // Lo que el modulo grabar esta grabando ({ que, desde, ... }) o null; la barra lo muestra.
    property var grabando: null

    // El modulo portapapeles, si esta activo (cosas, copiar, paraLlevar, resumen): la canasta ensena lo ultimo copiado.
    property var portapapeles: null

    // El modulo hora, si esta activo (ir, copiar, resta, letrero, corre, empezar, pausar): lo abre el reloj de la barra.
    property var hora: null

    // El menu de apagar se llevo la galleta: la del menu de aplicaciones no se ve, para que sea la misma.
    property bool galletaFuera: false

    // Para que el aviso de volumen y brillo no salga de mas: cuantas vistas abiertas ya muestran cada uno,
    // y cuando un control de la UI sin panel (la rueda de la barra) cambio el volumen.
    property int conVolumen: 0
    property int conBrillo: 0
    property double volumenPuesto: 0

    // Ventanas que salen encima de todo desde otra (p. ej. los detalles de una notificacion): mientras
    // haya alguna, quien se cierra al perder el cursor debe esperar.
    property int encimaDeTodo: 0

    property bool arrastra: false       // se arrastra algo del panel abierto (el portapapeles): no se cierra

    property string pantalla: ""        // puerto donde esta el panel abierto
    property string preferida: ""       // a donde irse si su pantalla desaparece ("" = la primera)
    signal mudar(string puerto)         // pasar el panel abierto a otra pantalla
}
