#!/bin/sh
# bloquear.sh [suspender|hibernar]: bloquea la sesion y no termina hasta que niri confirma que todo quedo tapado.
# Solo entonces suspende o hiberna: si el bloqueo falla, la computadora no se duerme abierta.
aqui=$(dirname "$(realpath "$0")")
# De uno en uno: dos ordenes a la vez (la tapa y la inactividad) chocarian al crear el servicio.
exec 9< "$0"
flock -w 20 9
if ! systemctl --user -q is-active escritorio-bloqueo.service; then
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
flock -u 9
case $1 in suspender) systemctl suspend ;; hibernar) systemctl hibernate ;; esac
