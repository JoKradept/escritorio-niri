//@ pragma UseQApplication
// DefaultEnv: si nucleo/reiniciar.sh ya puso otra escala (ajustes > Tamaño), gana esa.
//@ pragma DefaultEnv QT_SCALE_FACTOR = 1.2
import QtQuick
import Quickshell
import Quickshell.Io
import qs.nucleo
import qs.modulos.pantallas
import qs.modulos.audio
import qs.modulos.paleta
import qs.modulos.animaciones
import qs.modulos.aplicaciones
import qs.modulos.ajustes
import qs.modulos.fondo
import qs.modulos.permisos
import qs.modulos.barra
import qs.modulos.portapapeles
import qs.modulos.grabar
import qs.modulos.bloqueo
import qs.modulos.apagar
import qs.modulos.aspecto
import qs.modulos.ventanas
import qs.modulos.dispositivos
import qs.modulos.energia
import qs.modulos.sistema
import qs.modulos.hora

// Punto de entrada. Cada modulo se carga solo si esta activo en modulos.json.
// Los modulos no se importan entre si: solo usan qs.nucleo.
ShellRoot {
    id: raiz
    Component.onCompleted: Canal.escucha = true

    FileView {
        id: archivo
        path: Quickshell.shellPath("modulos.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var activos: {
        try {
            return JSON.parse(archivo.text());
        } catch (e) {
            return {};
        }
    }

    LazyLoader {
        active: raiz.activos.permisos === true
        Permisos {}
    }
    LazyLoader {
        active: raiz.activos.fondo === true
        Fondo {}
    }
    LazyLoader {
        active: raiz.activos.ajustes === true
        Ajustes {}
    }
    LazyLoader {
        active: raiz.activos.pantallas === true
        Pantallas {}
    }
    LazyLoader {
        active: raiz.activos.audio === true
        Audio {}
    }
    LazyLoader {
        active: raiz.activos.audio === true
        Volumenes {}
    }
    LazyLoader {
        active: raiz.activos.audio === true
        AvisoVolumen {}
    }
    LazyLoader {
        active: raiz.activos.paleta === true
        Paleta {}
    }
    LazyLoader {
        active: raiz.activos.animaciones === true
        Animaciones {}
    }
    LazyLoader {
        active: raiz.activos.aplicaciones === true
        Aplicaciones {}
    }
    LazyLoader {
        active: raiz.activos.barra === true
        Barra {}
    }
    LazyLoader {
        active: raiz.activos.portapapeles === true
        Portapapeles {}
    }
    LazyLoader {
        active: raiz.activos.grabar === true
        Grabar {}
    }
    LazyLoader {
        active: raiz.activos.bloqueo === true
        Bloqueo {}
    }
    LazyLoader {
        active: raiz.activos.hora === true
        Hora {}
    }
    LazyLoader {
        active: raiz.activos.apagar === true
        Apagar {}
    }
    LazyLoader {
        active: raiz.activos.aspecto === true
        AjustesAspecto {}
    }
    LazyLoader {
        active: raiz.activos.ventanas === true
        AjustesVentanas {}
    }
    LazyLoader {
        active: raiz.activos.dispositivos === true
        AjustesDispositivos {}
    }
    LazyLoader {
        active: raiz.activos.energia === true
        AjustesEnergia {}
    }
    LazyLoader {
        active: raiz.activos.sistema === true
        AjustesSistema {}
    }
}

