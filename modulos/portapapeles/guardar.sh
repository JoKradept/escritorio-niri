#!/bin/sh
# Lo llama `wl-paste --watch` cada vez que se copia algo, con lo copiado en la entrada.
#   guardar.sh <carpeta> [maximo]      guarda lo que llega por la entrada
#   guardar.sh <carpeta> purgar        solo borra lo que ya pasa de los limites
#   guardar.sh <carpeta> bloqueo       se bloqueo la pantalla: si asi se eligio, borra todo menos lo fijado
# Los limites salen de los ajustes (ajustes.json, claves "portapapeles.*"); se leen en cada copia.
# Cada cosa va en un archivo con el nombre de su md5 (asi lo repetido no se duplica: solo sube);
# el orden es la fecha del archivo. Lo marcado como secreto (contrasenas de un gestor) no se guarda.
dir=${1:?falta la carpeta}
ajustes=${XDG_CONFIG_HOME:-$HOME/.config}/escritorio/ajustes.json
ajuste() { jq -r --arg k "portapapeles.$1" '.[$k] | if . == null then empty else . end' "$ajustes" 2>/dev/null; }
# numero <clave> <fabrica>
numero() { v=$(ajuste "$1"); case $v in ''|*[!0-9]*) echo "$2" ;; *) echo "$v" ;; esac; }
modo="" todo=""
if [ "$2" = purgar ]; then modo=purgar; max=$(numero maximo 150); else max=$(numero maximo "${2:-150}"); fi
[ "$max" -gt 0 ] 2>/dev/null || max=150      # 0 borraria todo

# Las fijadas (portapapeles.json, junto a la carpeta) no cuentan ni se borran.
purgar() {
    fijas="$dir.json"
    [ -e "$fijas" ] || fijas=/dev/null
    ahora=$(date +%s)
    edad=$(($(numero dias 0) * 86400))
    encendida=0
    [ "$(ajuste alEncender)" = true ] && encendida=$((ahora - $(cut -d. -f1 /proc/uptime)))
    [ "$todo" ] && encendida=$((ahora + 1))     # todo es "de antes"
    n=0
    ls -1t "$dir" 2>/dev/null | while read -r f; do
        grep -qF "\"$f\"" "$fijas" && continue
        n=$((n + 1))
        cuando=$(stat -c %Y "$dir/$f") || continue
        if [ "$n" -gt "$max" ] || { [ "$edad" -gt 0 ] && [ $((ahora - cuando)) -ge "$edad" ]; } || [ "$cuando" -lt "$encendida" ]; then
            rm -f -- "${dir:?}/${f:?}"
        fi
    done
}
if [ "$modo" = purgar ]; then purgar; exit 0; fi
if [ "$2" = bloqueo ]; then
    [ "$(ajuste alBloquear)" = true ] || exit 0
    todo=si; purgar
    wl-copy --clear
    exit 0
fi
case "$CLIPBOARD_STATE" in
    sensitive) cat > /dev/null; exit 0 ;;
    nil|clear) exit 0 ;;
esac
# En pausa se lee y se tira: el vigia sigue, asi al reanudar no se guarda lo copiado mientras tanto.
if [ "$(ajuste pausado)" = true ]; then cat > /dev/null; exit 0; fi
mkdir -p "$dir"
tmp=$(mktemp "$dir/.nuevo.XXXXXX") || exit 1
cat > "$tmp"
if [ ! -s "$tmp" ]; then rm -f "$tmp"; exit 0; fi
tipo=$(file -b --mime-type "$tmp")
case "$tipo" in
    image/*)
        tope=$(($(numero mb 0) * 1048576))
        if [ "$(ajuste imagenes)" = false ] || { [ "$tope" -gt 0 ] && [ "$(stat -c %s "$tmp")" -gt "$tope" ]; }; then rm -f "$tmp"; exit 0; fi
        ext=img ;;
    text/*|application/json|application/xml|inode/x-empty) ext=txt ;;
    *) if grep -Iq . "$tmp"; then ext=txt; else rm -f "$tmp"; exit 0; fi ;;
esac
suma=$(md5sum < "$tmp" | cut -c1-32)
mv -f "$tmp" "$dir/$suma.$ext"
touch "$dir/$suma.$ext"
purgar
echo nuevo
