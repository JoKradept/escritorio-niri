import QtQuick
import Quickshell
import qs.nucleo

// Repeater cuyas filas entran y salen con Aparece, y se deslizan si cambian de lugar. Lo que se va se queda hasta terminar.
//   Vivos { valores: redes; clave: r => r.ruta; Renglon { required property var modelData; ... } }
// La misma `clave` es la misma fila: al releer la lista no se rehace, solo cambia su modelData.
Repeater {
    id: vivos

    property var valores: []
    property var clave: v => v
    default property Component fila
    property var lista: []                  // [{ id, dato, sale }]
    property bool listo: false

    // Un objeto del sistema puede dejar de existir al salir de la lista: no se guarda.
    function esObjeto(v) { return typeof v === "object" && String(v).includes("(0x"); }
    function juntar() {
        const van = [...valores].map(v => ({ id: String(clave(v)), dato: v, sale: false })), hay = new Set(van.map(v => v.id));
        lista.forEach((v, i) => {
            if (hay.has(v.id)) return;
            const previo = lista[i - 1]?.id;
            van.splice(van.findIndex(n => n.id === previo) + 1, 0, { id: v.id, dato: esObjeto(v.dato) ? null : v.dato, sale: true });
        });
        lista = van;
    }
    onValoresChanged: if (listo) juntar()
    Component.onCompleted: { listo = true; juntar(); }
    function quitar(id) { lista = lista.filter(v => v.id !== id || !v.sale); }

    model: ScriptModel { values: vivos.lista; objectProp: "id" }
    delegate: Aparece {
        id: sitio
        required property var modelData
        required property int index
        property Item hecho: null
        lugar: index
        mostrar: !modelData.sale
        onFin: { const id = modelData.id; Qt.callLater(() => vivos.quitar(id)); }
        onModelDataChanged: poner()
        Component.onCompleted: poner()
        function poner() {
            if (modelData.sale) {
                if (modelData.dato === null && hecho) { fijo = cuerpo.implicitHeight; hecho.destroy(); hecho = null; }
            } else if (hecho) hecho.modelData = modelData.dato;
            else { hecho = vivos.fila.createObject(cuerpo, { modelData: modelData.dato }); fijo = -1; }
        }
    }
}
