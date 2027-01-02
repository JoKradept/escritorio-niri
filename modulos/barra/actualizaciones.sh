#!/bin/sh
# Actualizaciones pendientes de pacman y del AUR, sin tocar la lista de paquetes del sistema (como checkupdates).
#   actualizaciones.sh revisar      baja la lista y la escribe: «nombre vieja nueva repo|aur» por renglon
#   actualizaciones.sh quedan       lo mismo, con lo ya bajado: rapido y sin red
#   actualizaciones.sh instalar     en una terminal; al terminar marca `listo`
command -v pacman >/dev/null && command -v fakeroot >/dev/null || exit 3
D=${XDG_CACHE_HOME:-$HOME/.cache}/escritorio/pacman
mkdir -p "$D"; touch -a "$D/aur" "$D/listo"
ln -sfn "${PACMAN_LOCAL:-/var/lib/pacman/local}" "$D/local"
aur=$(command -v yay || command -v paru)
case $1 in
instalar)
    if [ "$aur" ]; then "$aur" -Syu; else sudo pacman -Syu; fi
    date > "$D/listo"
    printf '\nEnter para cerrar '; read -r _
    exit;;
revisar)
    fakeroot -- pacman -Sy --disable-sandbox --dbpath "$D" --logfile /dev/null >/dev/null 2>&1 || exit 1
    if [ "$aur" ]; then "$aur" -Qua 2>/dev/null > "$D/aur.nuevo"; mv "$D/aur.nuevo" "$D/aur"; fi;;
esac
# «[ignored]»: las que el usuario pidio no actualizar. yay agrega ademas la edad: «[8h39m]».
pacman -Qu --dbpath "$D" 2>/dev/null | grep -vi '\[ignored' | awk '{ print $1, $2, $4, "repo" }'
grep -vi '\[ignored' "$D/aur" | while read -r n v _ nueva _; do [ "$(pacman -Q "$n" 2>/dev/null)" = "$n $v" ] && echo "$n $v $nueva aur"; done
exit 0
