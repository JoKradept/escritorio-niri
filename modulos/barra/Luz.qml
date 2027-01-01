import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Seccion del brillo (va en Energia): una barra por monitor y, si hay varios, una para todos.
Rubro {
    id: panel
    titulo: "Brillo"
    Component.onCompleted: { Paneles.conBrillo++; Brillo.leer(); }
    Component.onDestruction: Paneles.conBrillo--

    function nombre(p) { return p.startsWith("eDP") ? "Pantalla de la laptop" : "Monitor " + p; }
    component Aviso: Letra { Layout.fillWidth: true; wrapMode: Text.Wrap; osu: 14; peso: Font.Medium; tono: Tema.panel.textoSuave }

    Aparece { mostrar: Brillo.leyendo && Brillo.monitores.length === 0; Aviso { text: "Buscando tus monitores…" } }
    Aparece {
        mostrar: Brillo.monitores.length > 1
        RenglonBarra {
            icono: "󰖨"
            ayuda: "Al máximo"
            texto: "Todos"
            valor: Brillo.promedio
            onMovido: v => Brillo.todos(v)
            onAlternado: Brillo.todos(1)
        }
    }
    Vivos {
        valores: Brillo.monitores.map(x => x.puerto)
        RenglonBarra {
            required property var modelData
            readonly property var m: Brillo.monitores.find(x => x.puerto === modelData) ?? { puerto: "", tipo: "", valor: 0 }
            icono: m.tipo === "laptop" ? "󰌢" : "󰍹"
            ayuda: "Al máximo"
            texto: panel.nombre(m.puerto)
            valor: m.valor
            onMovido: v => Brillo.poner(m.puerto, v)
            onAlternado: Brillo.poner(m.puerto, 1)
        }
    }
    Aparece {
        mostrar: Brillo.sinBrillo.length > 0
        Aviso {
            text: !Brillo.hayDdcutil ? "Para cambiar el brillo de los monitores externos falta un programa. Instálalo con:\nsudo pacman -S ddcutil"
                : Brillo.sinBrillo.map(p => panel.nombre(p)).join(" y ") + (Brillo.sinBrillo.length > 1 ? " no dejan" : " no deja") + " cambiar su brillo desde la computadora. Revisa que DDC/CI esté activado en el menú del monitor."
        }
    }
}
