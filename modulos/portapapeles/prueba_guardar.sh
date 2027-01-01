#!/bin/sh
# Pruebas de guardar.sh en una carpeta temporal:  sh prueba_guardar.sh
g=$(cd "$(dirname "$0")" && pwd)/guardar.sh
t=$(mktemp -d) || exit 1
trap 'rm -rf "${t:?}"' EXIT
export XDG_CONFIG_HOME="$t/conf"
mkdir -p "$t/conf/escritorio"
d="$t/portapapeles"
aj() { printf '%s' "$1" > "$t/conf/escritorio/ajustes.json"; }
copia() { printf '%s' "$1" | sh "$g" "$d" 150 > /dev/null; }
cuantas() { ls "$d" 2>/dev/null | wc -l; }
es() { [ "$(cuantas)" -eq "$1" ] || { echo "FALLA: $2: hay $(cuantas), esperaba $1"; exit 1; }; }

copia uno; copia dos; es 2 "sin ajustes guarda"
printf secreto | CLIPBOARD_STATE=sensitive sh "$g" "$d"; es 2 "una contrasena no se guarda"
aj '{"portapapeles.pausado": true}'; copia tres; es 2 "en pausa no guarda"
aj '{"portapapeles.imagenes": false}'; printf '\211PNG\r\n\032\n\000\000\000\rIHDR\000\000\000\001\000\000\000\001' | sh "$g" "$d"; es 2 "sin imagenes"
aj '{"portapapeles.maximo": 1}'; touch -d '1 hour ago' "$d"/*; sh "$g" "$d" purgar; es 1 "maximo"
aj '{"portapapeles.dias": 1}'; touch -d '3 days ago' "$d"/*; copia nuevo; es 1 "dias"
f=$(ls "$d"); printf '{"fijas":["%s"]}' "$f" > "$d.json"
touch -d '400 days ago' "$d/$f"
aj '{"portapapeles.dias": 1, "portapapeles.alEncender": true}'; sh "$g" "$d" purgar; es 1 "lo fijado se queda"
rm "$d.json"; sh "$g" "$d" purgar; es 0 "empezar vacio"
mkdir -p "$t/bin"; printf '#!/bin/sh\n' > "$t/bin/wl-copy"; chmod +x "$t/bin/wl-copy"; PATH="$t/bin:$PATH"
aj '{}'; copia a; copia b; sh "$g" "$d" bloqueo; es 2 "bloquear no borra si no se eligio"
f=$(ls "$d" | head -1); printf '{"fijas":["%s"]}' "$f" > "$d.json"
aj '{"portapapeles.alBloquear": true}'; sh "$g" "$d" bloqueo; es 1 "al bloquear queda solo lo fijado"
rm "$d.json"; sh "$g" "$d" bloqueo; es 0 "al bloquear, vacio"
aj 'roto'; copia cuatro; es 1 "ajustes rotos: como de fabrica"
echo "guardar.sh: bien"
