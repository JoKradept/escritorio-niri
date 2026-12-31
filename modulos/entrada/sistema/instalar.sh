#!/bin/bash
# Instala (o actualiza) la pantalla de inicio de sesion:   sudo ./instalar.sh
# La quita y regresa a la consola:                          sudo ./instalar.sh quitar
# Si algo sale mal: Ctrl+Alt+F2 da una consola normal; ahi, `sudo systemctl disable greetd` y reiniciar.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Va con sudo."; exit 1; }
if [ "${1:-}" = quitar ]; then
    systemctl disable greetd.service
    echo "Listo: al reiniciar vuelve la consola de antes."
    exit
fi
aqui=$(dirname "$(realpath "$0")"); proyecto=$(realpath "$aqui/../../.."); destino=/usr/share/escritorio-entrada
pacman -S --needed greetd
# Copia aparte: el usuario "greeter" no puede leer tu carpeta personal.
rm -rf /usr/share/escritorio-entrada
install -d "$destino/nucleo"
install -m644 "$proyecto"/nucleo/* "$destino/nucleo/"
install -m644 "$aqui"/../*.qml "$aqui/niri.kdl" "$destino/"
install -m755 "$aqui/escritorio-entrada" /usr/local/bin/escritorio-entrada
# Carpeta donde el servicio "pantallas" de tu sesion deja como quedaron las pantallas; el login la lee.
install -d -m755 -o "${SUDO_USER:-root}" /var/lib/escritorio-entrada
[ -e /etc/greetd/config.toml.original ] || cp /etc/greetd/config.toml /etc/greetd/config.toml.original
cat > /etc/greetd/config.toml <<'X'
[terminal]
vt = 1

[default_session]
command = "/usr/local/bin/escritorio-entrada"
user = "greeter"
X
systemctl enable greetd.service
echo "Listo: sale en el proximo reinicio. Tu sesion de ahora no se toca."
