// Que ventana cuenta como juego. Los lanzadores no, aunque digan ser de juegos.
function esJuego(appId, categorias) {
    if (/^(steam|com\.heroicgameslauncher\.hgl|lutris|net\.lutris\.Lutris|bottles|com\.usebottles\.bottles)$/.test(appId)) return false;
    if (/^steam_app_(\d+|default)$|\.exe$|^gamescope$|^osu!$/i.test(appId)) return true;
    return Array.from(categorias || []).indexOf("Game") >= 0;
}
