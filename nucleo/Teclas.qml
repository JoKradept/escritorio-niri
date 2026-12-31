import QtQuick
import qs.nucleo

// El sonido de escribir en un TextInput (solo en el perfil "osu"). En las contrasenas no suena.
//   Teclas { target: entrada }
Connections {
    property int largo: 0
    readonly property bool suena: Sonidos.completo && target && target.echoMode === TextInput.Normal
    function onTextChanged() {
        const n = target.text.length, menos = n < largo;
        largo = n;
        if (!suena || !target.activeFocus) return;
        const c = target.text[target.cursorPosition - 1] ?? "";
        Sonidos.toca(menos ? "key-delete" : c !== c.toLowerCase() ? "key-caps" : "key-press-" + (1 + Math.floor(Math.random() * 4)));
    }
    function onAccepted() { if (suena) Sonidos.toca("key-confirm"); }
}
