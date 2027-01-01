// node modulos/ventanas/prueba.js   revisa el KDL (con niri validate) y las filas de atajos.
const fs = require("fs"), os = require("os"), assert = require("assert"), { execFileSync } = require("child_process");
const carga = (f, n) => new Function(fs.readFileSync(__dirname + "/" + f, "utf8").replace(".pragma library", "") + "return {" + n + "};")();
globalThis.Qt = { NoModifier: 0, ShiftModifier: 1, ControlModifier: 2, AltModifier: 4, MetaModifier: 8, Key_A: 65, Key_Z: 90, Key_F1: 1001, Key_F24: 1024, Key_Left: 2001, Key_Meta: 2002, Key_Print: 2003 };
const V = carga("ventanas.js", "fabrica, kdl"), A = carga("atajos.js", "filas, presionadas");

const base = { "layout.gaps": [14], "layout.border.off": [true], "window-rule.geometry-corner-radius": [12], "input.focus-follows-mouse.max-scroll-amount": ["0%"] };
const f = V.fabrica(base);
assert.deepStrictEqual([f.espacio, f.radio, f.borde, f.sigue, f.limite, f.anillo, f.ancho], [14, 12, false, true, 0, true, "base"]);
assert.strictEqual(V.kdl({}, base), "\n");
assert(V.kdl({ bordeAncho: 6 }, base).includes("off"), "el ancho solo no debe prender el borde");
assert(!V.kdl({ espacio: "1; quit" }, base).includes("quit"));

const todo = V.kdl({ espacio: 20, ancho: 0.66667, centrar: "always", unica: false, izquierda: 8, anillo: false, anilloAncho: 5, borde: true, bordeAncho: 2,
    sombra: true, sombraSuave: 10, sombraTamano: 2, radio: 0, opacidad: 90, sigue: true, limite: -1, salta: true, regresa: true, vacio: true,
    esquina: "no", zoom: 40, pegar: false, ayuda: false, pestanas: "tabbed", lado: "top", unaSola: true }, base);
const tmp = fs.mkdtempSync(os.tmpdir() + "/ventanas-") + "/t.kdl";
for (const texto of [todo, V.kdl({ esquina: "bottom-right", pegar: true, ayuda: true }, {})]) {
    fs.writeFileSync(tmp, texto);
    execFileSync("/usr/bin/niri", ["validate", "-c", tmp], { stdio: "pipe" });
}
fs.rmSync(require("path").dirname(tmp), { recursive: true });

const b = (teclas, accion, args = [], titulo = "") => ({ teclas, accion, args, titulo });
const filas = A.filas([b("Mod+1", "focus-workspace", ["1"]), b("Mod+2", "focus-workspace", ["2"]), b("Mod+3", "focus-workspace", ["3"]),
    b("Mod+Left", "focus-column-left"), b("Mod+H", "focus-column-left"),
    b("XF86AudioLowerVolume", "spawn-sh", ["~/.config/quickshell/escritorio/atajo volumen bajar || wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05-"])]);
assert.deepStrictEqual(filas.map(x => x.texto), ["Enfocar la columna de la izquierda", "Ir al espacio de trabajo (por número)", "Bajar el volumen"]);
assert.deepStrictEqual(filas[0].combos, [["Super", "←"], ["Super", "H"]]);
assert.deepStrictEqual(filas[1].combos, [["Super", "1 – 3"]]);
assert.deepStrictEqual(filas.map(x => x.crudas), [["Mod+Left", "Mod+H"], [""], ["XF86AudioLowerVolume"]]);
assert.deepStrictEqual(A.filas([b("Mod", "spawn", ["qs", "ipc", "call", "barra", "asomar"]), b("Mod+5", "focus-workspace", ["5"])]).map(x => x.crudas), [[""], ["Mod+5"]]);
assert.strictEqual(A.presionadas(2002, 8, 133), null);
assert.strictEqual(A.presionadas(33, 9, 10).teclas, "Mod+Shift+1");
assert.strictEqual(A.presionadas(84, 8, 28).teclas, "Mod+T");
assert.strictEqual(A.presionadas(2001, 6, 113).teclas, "Ctrl+Alt+Left");
assert.strictEqual(A.presionadas(1012, 0, 96).teclas, "F12");
assert(A.presionadas(84, 1, 28).falta && A.presionadas(63, 9, 61).falta);
assert(filas[0].palabras.includes("Super izquierda"));
console.log("bien");
