#!/bin/sh
# prueba_firewall.sh: firewall.py con el ufw verdadero, en un espacio aislado (otra red y otro /etc/ufw): el del equipo no se toca.
aqui=$(dirname "$(realpath "$0")")
if [ "$1" != dentro ]; then d=$(mktemp -d); cp -r /etc/ufw "$d/ufw" 2>/dev/null; cp /etc/default/ufw "$d/default"; unshare -rnm "$0" dentro "$d"; s=$?; rm -rf "$d"; exit $s; fi
d=$2
for f in /usr/share/ufw/before.init /usr/share/ufw/after.init; do [ -e "$f" ] && cp "$f" "$d/ufw/"; done
rm -f "$d"/ufw/*.init; mount --bind "$d/ufw" /etc/ufw && mount --bind "$d/default" /etc/default/ufw && mount -t tmpfs t /run && mkdir -p /run/lock || exit 1
mkdir "$d/bin"; printf '#!/bin/sh\nexec "$@"\n' > "$d/bin/pkexec"; chmod +x "$d/bin/pkexec"; PATH=$d/bin:$PATH
f() { python3 "$aqui/firewall.py" "$@"; }
es() { f leer | python3 -c "import json,sys; d=json.load(sys.stdin); ok=eval(sys.argv[2]); print('bien ' if ok else 'FALLA', sys.argv[1]); ok or print(d); sys.exit(not ok)" "$1" "$2" || mal=1; }
f apagar; es "apagado" "not d['prendido']"
f prender; es "prendido" "d['prendido']"
f permitir 1714:1764/tcp 1714:1764/udp 22/tcp; es "permite tres" "sorted((r['puerto'],r['proto'],len(r['de'])) for r in d['reglas'])==[('1714:1764','tcp',4),('1714:1764','udp',4),('22','tcp',4)]"
iptables -S ufw-user-input | grep -q -- "-s 192.168.0.0/16 .*1714:1764.*ACCEPT" && echo "bien  llega a iptables" || { echo "FALLA iptables"; mal=1; }
ufw allow 8080/tcp >/dev/null; ufw allow Syncthing >/dev/null 2>&1
es "una de otro lado" "any(r['puerto']=='8080' and r['de']==['cualquiera','cualquiera'] and r['propia'] for r in d['reglas'])"
f quitar 8080/tcp 1714:1764/tcp 1714:1764/udp; es "quita" "[r['puerto'] for r in d['reglas'] if r['propia']]==['22']"
f permitir '22;id/tcp' 2>/dev/null && { echo "FALLA acepta basura"; mal=1; } || echo "bien  rechaza lo que no es un puerto"
f permitir 99999/tcp 2>/dev/null && { echo "FALLA 99999"; mal=1; } || echo "bien  rechaza 99999"
exit ${mal:-0}
