import QtQuick
import Quickshell
import qs.nucleo

// FondoTriangulos hecho imagen. Con las figuras vivas, cada pantalla ocupaba ~100 MB de la grafica para algo que
// no se mueve. Se dibuja una vez, a la medida exacta de la pantalla, y queda en la cache; los siguientes
// arranques leen la imagen y las figuras no se crean.
Item {
    id: quieto
    required property var pantalla      // sus medidas se saben antes que las de la ventana
    readonly property string nombre: pantalla.name
    // Todo lo que cambia el dibujo. El primero es la version de FondoTriangulos: subirlo si cambia.
    readonly property string clave: [1, nombre, pantalla.width, pantalla.height, pantalla.devicePixelRatio, Tema.tono, Tema.intensidad, Preferencias.leer("fondo.lineas", 1)].join()
    readonly property string base: "fondo-" + nombre.replace(/[^\w-]/g, "_") + "-"
    readonly property string archivo: Quickshell.cachePath(base + Qt.md5(clave) + ".png")
    property bool falta: false          // no hay imagen de este dibujo: toca hacerla

    onArchivoChanged: junta.restart()
    Component.onCompleted: { junta.stop(); leer(); }
    Timer { id: junta; interval: 0; onTriggered: quieto.leer() }
    function leer() {
        foto.source = "";
        foto.source = "file://" + archivo.split("/").map(encodeURIComponent).join("/");
        falta = foto.status !== Image.Ready;
        if (falta) espera.restart(); else { espera.stop(); suelta.start(); }
    }

    Image { id: foto; anchors.fill: parent; cache: false }
    Loader {
        id: dibujo
        anchors.fill: parent
        active: quieto.falta
        sourceComponent: FondoTriangulos { nombre: quieto.nombre }
    }
    // Espera a que el color deje de cambiar (se arrastra) y a que ya este en pantalla.
    Timer {
        id: espera
        interval: 800
        onTriggered: {
            const a = quieto.archivo;
            if (!(quieto.Window.window?.visible ?? false) || !dibujo.item) { restart(); return; }
            dibujo.item.grabToImage(r => {
                if (a !== quieto.archivo || !r.saveToFile(a)) return;       // sin cache se queda el dibujo
                Quickshell.execDetached(["find", a.slice(0, a.lastIndexOf("/")), "-maxdepth", "1", "-name", quieto.base + "*.png", "!", "-path", a, "-delete"]);
                quieto.leer();
            });
        }
    }
    // Qt suelta lo de la grafica al pasar unos cuadros, y esta ventana quieta ya no dibuja ninguno.
    FrameAnimation { id: suelta; onTriggered: if (currentFrame > 8) { stop(); reset(); } }
}
