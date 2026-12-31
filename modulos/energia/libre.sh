#!/bin/sh
# libre.sh pantallas|suspender: sale con 0 si hacerlo no corta nada. Lo pregunta Inactividad.qml.
systemctl --user -q is-active escritorio-grabar.service && exit 1
case $(niri msg --json casts 2>/dev/null) in ""|"[]") ;; *) exit 1 ;; esac     # pantalla compartida
[ "$1" = suspender ] || exit 0
# Si suspender pide contrasena, sin nadie enfrente solo dejaria una ventana esperando.
[ "$(busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager CanSuspend)" = 's "yes"' ]
