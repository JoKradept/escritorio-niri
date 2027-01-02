#!/bin/sh
# La pantalla del telefono en una ventana (scrcpy, por el cable o por WiFi con la depuracion inalambrica).
#   pantalla-telefono.sh ver [titulo]           sale con 3 si no hay telefono, con 4 si falta aceptar en el
#   pantalla-telefono.sh emparejar 123456       con el codigo que ensena el telefono
#   pantalla-telefono.sh qr                     escribe "qr <imagen>" y espera dos minutos a que el telefono lo lea; "uniendo" al leerlo
command -v adb >/dev/null && command -v scrcpy >/dev/null || { echo "Faltan scrcpy y android-tools" >&2; exit 5; }
servicio() { adb mdns services 2>/dev/null | awk -v s="$1" 'index($0, s) { print $NF; exit }'; }
listo() { adb devices 2>/dev/null | awk '$2 == "device" { print $1; exit }'; }
buscar() { i=0; while [ $i -lt 8 ]; do a=$(servicio "$1"); [ -n "$a" ] && { echo "$a"; return; }; i=$((i+1)); sleep 0.5; done; return 1; }
imagen=$XDG_RUNTIME_DIR/escritorio-telefono-qr.png
pgrep -x adb >/dev/null && ya=1
trap 'rm -f "$imagen"; [ "$ya" ] || adb kill-server 2>/dev/null' EXIT; trap 'exit 1' TERM INT
# adb pair sale con 0 aunque falle.
unir() { adb pair "$1" "$2" </dev/null 2>&1 | grep -q "^Successfully"; }
azar() { tr -dc a-z0-9 </dev/urandom | head -c "$1"; }
case $1 in
emparejar)
    donde=$(buscar _adb-tls-pairing) || { echo "No se ve el teléfono: deja abierta la pantalla del código" >&2; exit 1; }
    unir "$donde" "$2" || { echo "El código no es correcto o ya venció" >&2; exit 1; }
    ;;
qr)
    # El telefono, al leerlo, se anuncia con este nombre y espera esta clave. Son nuevos cada vez.
    nombre=escritorio-$(azar 8) clave=$(azar 12)
    (umask 077; qrencode -o "$imagen" -s 8 -m 2 --foreground=1b1b24 --background=ffffff "WIFI:T:ADB;S:$nombre;P:$clave;;") || { echo "No se pudo hacer el QR" >&2; exit 1; }
    echo "qr $imagen"
    i=0
    while [ $i -lt 120 ]; do
        donde=$(servicio "$nombre")
        if [ -n "$donde" ]; then echo uniendo; unir "$donde" "$clave" && exit 0; echo "El teléfono no aceptó: haz otro QR" >&2; exit 1; fi
        i=$((i+1)); sleep 1
    done
    exit 2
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
