#!/bin/bash
# reiniciar.sh <pid> [escala]: cierra la UI y la lanza igual (misma orden, carpeta y entorno), con otra escala.
# Sin escala queda la de fabrica. Se lanza desligado de la UI. No reinicia con una grabacion en curso.
pid=$1 escala=$2
systemctl --user -q is-active escritorio-grabar && exit 3
mapfile -d '' orden < "/proc/$pid/cmdline" || exit 1
mapfile -d '' entorno < "/proc/$pid/environ" || exit 1
[ ${#orden[@]} -gt 0 ] || exit 1
# Tras un fallo, Quickshell se relanza solo sin argumentos: hay que decirle cual es la UI. Sin resolver enlaces:
# de la ruta sale el nombre de su carpeta de estado.
[ ${#orden[@]} -gt 1 ] || orden+=(-p "$(dirname "$(dirname "$0")")")
cd "/proc/$pid/cwd" 2>/dev/null && cd "$(pwd -P)"
limpio=()
for v in "${entorno[@]}"; do
    case $v in QT_SCALE_FACTOR=* | ESCRITORIO_ESCALA=* | __QUICKSHELL_CRASH_*) ;; *) limpio+=("$v") ;; esac
done
# ESCRITORIO_ESCALA: la UI nueva sabe que ya se intento y no vuelve a reiniciarse sola.
[ -z "$escala" ] || limpio+=("QT_SCALE_FACTOR=$escala" "ESCRITORIO_ESCALA=$escala")
kill "$pid" || exit 1
for _ in $(seq 100); do kill -0 "$pid" 2>/dev/null || break; sleep .1; done
kill -0 "$pid" 2>/dev/null && exit 1
exec env -i "${limpio[@]}" "${orden[@]}"
