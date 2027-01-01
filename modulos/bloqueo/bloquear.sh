#!/bin/sh
# bloquear.sh [suspender|hibernar|inactividad]: bloquea la sesion y no termina hasta que niri confirma que todo quedo tapado.
# Solo entonces suspende o hiberna: si el bloqueo falla, la computadora no se duerme abierta.
aqui=$(dirname "$(realpath "$0")")
# De uno en uno: dos ordenes a la vez (la tapa y la inactividad) chocarian al crear el servicio.
exec 9< "$0"
flock -w 20 9
# Hasta que hora basta tocar algo para volver sin contrasena: solo si bloqueo por inactividad. Cualquier otra orden
# (a mano, la tapa, suspender) la anula, y es una hora fija: si el proceso se cae y vuelve, no empieza de nuevo.
gracia="$XDG_RUNTIME_DIR/escritorio-gracia"
ajustes="${XDG_CONFIG_HOME:-$HOME/.config}/escritorio/ajustes.json"
[ "$1" = inactividad ] || echo 0 > "$gracia"
if ! systemctl --user -q is-active escritorio-bloqueo.service; then
    if [ "$1" = inactividad ]; then
        s=$(jq -r '."bloqueo.gracia" // 0' "$ajustes" 2>/dev/null)
        case $s in 5|10|30) echo $(($(date +%s) + s)) > "$gracia" ;; *) echo 0 > "$gracia" ;; esac
    fi
    systemd-run --user --quiet --collect --unit=escritorio-bloqueo --service-type=notify \
        -p NotifyAccess=all -p TimeoutStartSec=15 -p PartOf=graphical-session.target \
        -p Restart=on-failure -p RestartForceExitStatus="SIGTERM SIGINT SIGHUP" -p RestartSec=1 -p StartLimitIntervalSec=0 \
        -E QT_SCALE_FACTOR="${QT_SCALE_FACTOR:-1.2}" \
        -E WAYLAND_DISPLAY="$WAYLAND_DISPLAY" -E NIRI_SOCKET="$NIRI_SOCKET" -E XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
        qs -p "$aqui/../../bloqueo.qml" 9>&- || {
        notify-send -u critical "No se pudo bloquear" "Mira: journalctl --user -u escritorio-bloqueo"
        exit 1
    }
fi
# El portapapeles se vacia ya bloqueado (si asi se eligio). La UI dice donde guarda sus cosas.
[ -n "$ESCRITORIO_ESTADO" ] && sh "$aqui/../portapapeles/guardar.sh" "$ESCRITORIO_ESTADO/portapapeles" bloqueo
flock -u 9
case $1 in suspender) systemctl suspend ;; hibernar) systemctl hibernate ;; esac
