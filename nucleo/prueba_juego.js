// node nucleo/prueba_juego.js
const assert = require("assert");
eval(require("fs").readFileSync(__dirname + "/juego.js", "utf8"));
for (const id of ["steam_app_730", "steam_app_default", "witcher3.exe", "Juego.EXE", "gamescope", "osu!"]) assert(esJuego(id, []), id);
assert(esJuego("supertux2", ["Game", "ArcadeGame"]));
for (const id of ["steam", "com.heroicgameslauncher.hgl", "lutris", "net.lutris.Lutris", "bottles"]) assert(!esJuego(id, ["Game"]), id);
for (const id of ["zen", "mpv", "", "steam_app_", "cosa.exec"]) assert(!esJuego(id, ["Network"]), id);
assert(!esJuego("kitty", undefined));
console.log("bien");
