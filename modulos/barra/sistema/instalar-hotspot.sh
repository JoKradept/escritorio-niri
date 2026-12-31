#!/bin/bash
# Prepara el sistema para el hotspot de la barra:   sudo ./instalar-hotspot.sh
# Lo quita:                                          sudo ./instalar-hotspot.sh quitar
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Va con sudo."; exit 1; }
aqui=$(dirname "$(realpath "$0")")
if [ "${1:-}" = quitar ]; then
    systemctl disable --now hotspot-docker.service 2>/dev/null || true
    rm -f /etc/systemd/network/10-hotspot.network /etc/systemd/system/hotspot-docker.service
    systemctl daemon-reload
    networkctl reload
    echo "Listo: hotspot quitado."
    exit
fi
install -m644 "$aqui/10-hotspot.network" /etc/systemd/network/10-hotspot.network
networkctl reload
if systemctl list-unit-files docker.service >/dev/null 2>&1; then
    install -m644 "$aqui/hotspot-docker.service" /etc/systemd/system/hotspot-docker.service
    systemctl daemon-reload
    systemctl enable --now hotspot-docker.service
fi
echo "Listo: ya se puede prender el hotspot desde la barra (Internet)."
