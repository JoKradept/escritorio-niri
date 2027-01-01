#!/bin/sh
# La pantalla del telefono en una ventana (scrcpy, por el cable o por WiFi con la depuracion inalambrica).
#   pantalla-telefono.sh ver [titulo]           sale con 3 si no hay telefono, con 4 si falta aceptar en el
#   pantalla-telefono.sh emparejar 123456       con el codigo que ensena el telefono
command -v adb >/dev/null && command -v scrcpy >/dev/null || { echo "Faltan scrcpy y android-tools" >&2; exit 5; }
servicio() { adb mdns services 2>/dev/null | awk -v s="$1" 'index($0, s) { print $NF; exit }'; }
listo() { adb devices 2>/dev/null | awk '$2 == "device" { print $1; exit }'; }
buscar() { i=0; while [ $i -lt 6 ]; do a=$(servicio "$1"); [ -n "$a" ] && { echo "$a"; return; }; i=$((i+1)); sleep 0.5; done; return 1; }
pgrep -x adb >/dev/null || trap 'adb kill-server 2>/dev/null' EXIT
case $1 in
emparejar)
    donde=$(buscar _adb-tls-pairing) || { echo "No se ve el teléfono: deja abierta la pantalla del código" >&2; exit 1; }
    # adb pair sale con 0 aunque falle.
    adb pair "$donde" "$2" </dev/null 2>&1 | grep -q "^Successfully" || { echo "El código no es correcto o ya venció" >&2; exit 1; }
    ;;
ver)
    cual=$(listo)
    if [ -z "$cual" ]; then
        adb devices | grep -q "unauthorized" && exit 4
        donde=$(buscar _adb-tls-connect) && adb connect "$donde" >/dev/null 2>&1
        cual=$(listo)
    fi
    [ -n "$cual" ] || exit 3
    scrcpy --serial "$cual" --window-title "${2:-Teléfono}" --no-audio >/dev/null
    ;;
esac
