#!/bin/bash
# Cancelar la ventana de "Permiso de administrador" no cuenta como contrasena equivocada:
#   sudo ./arreglar-cancelar.sh          sudo ./arreglar-cancelar.sh quitar
# Al cancelar, pam_unix se queda sin respuesta (authtok_err / conv_err) y system-auth lo anotaba en faillock,
# que a los 3 bloquea la cuenta. Aqui, solo para polkit, eso termina sin anotarse. Una contrasena mala si cuenta.
set -euo pipefail
origen=${ORIGEN:-/etc/pam.d/system-auth}
destino=${DESTINO:-/etc/pam.d/polkit-1}
marca="# Hecho por escritorio-niri (arreglar-cancelar.sh)"
if [ -e "$destino" ] && ! grep -qxF "$marca" "$destino"; then echo "Ya existe $destino y no es de este script: no lo toco."; exit 1; fi
if [ "${1:-}" = quitar ]; then rm -f "$destino"; echo "Listo: quitado."; exit; fi
auth=$(grep -E '^-?auth' "$origen" | sed -E '/pam_unix\.so/s/\[success=([0-9]+) default=bad\]/[success=\1 authtok_err=die conv_err=die default=bad]/')
grep -q 'authtok_err=die.*pam_unix' <<< "$auth" || { echo "No reconozco $origen: no cambie nada."; exit 1; }
nuevo=$(mktemp "$destino.XXXXXX")
printf '#%%PAM-1.0\n%s\n%s\naccount    include      system-auth\npassword   include      system-auth\nsession    include      system-auth\n' "$marca" "$auth" > "$nuevo"
chmod 644 "$nuevo"
mv "$nuevo" "$destino"
echo "Listo: cancelar ya no cuenta como intento."
