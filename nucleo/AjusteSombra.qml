import QtQuick
import qs.nucleo

// Cuanto se oscurece lo que queda detras de un menu. Cada menu tiene el suyo: `clave` es la
// misma que usa su velo (ver Tema.velar).
Ajuste {
    required property string clave
    etiqueta: "Fondo oscuro"
    palabras: "oscurecer sombra velo detrás atenuar transparente dim backdrop"
    minimo: 0
    maximo: 150
    paso: 10
    predeterminado: 100
    valor: Tema.sombra(clave) * 100
    textoValor: valor === 0 ? "nada" : Math.round(valor) + "%"
    onMovido: v => { const n = Math.round(v / 10) / 10; Preferencias.poner(clave, n === 1 ? undefined : n); }
}
