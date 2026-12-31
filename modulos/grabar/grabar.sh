#!/bin/bash
# Graba con gpu-screen-recorder. Corre como servicio de usuario: recargar la UI no corta la grabacion.
#   grabar.sh empezar pantalla:HDMI-A-1|ventana|seccion:WxH+X+Y [audio] [opciones]     audio: "default_output|default_input"
#       opciones, separadas por comas:
#         privado    sin las apps ocultas al compartir. Va por el portal, que da la pantalla entera: la seccion se recorta al guardar.
#         sinpuntero | camara:derecha | camara:izquierda | recortar (el aviso ofrece recortar el video)
#   grabar.sh pausa                  detiene un momento la grabacion, o la sigue
#   grabar.sh repetir [pantalla:HDMI-A-1 [audio] [opciones]]    guarda en memoria los ultimos 30 s; sin nada, lo apaga
#   grabar.sh ultimos                pasa a un archivo lo que hay en memoria
#   grabar.sh listo guardar copiar ""|como|leer carpeta nombre formato qr (imagen WxH+0+0 +x+y)...    termina una captura (Captura.qml)
#   grabar.sh ventana [id]           foto de una ventana, que se abre para editarla; sin id se elige con un clic
#   grabar.sh cortar video inicio fin mp4|gif      un pedazo del video, en segundos
#   grabar.sh foto pantalla:HDMI-A-1|ventana            la toma niri: copia, guarda y avisa
#   grabar.sh detener | estado       estado: una linea JSON, o null si no se graba
UNIDAD=escritorio-grabar
ESTADO=$XDG_RUNTIME_DIR/escritorio-grabar.json
YO=$(realpath "$0")
REPITE=escritorio-repetir
carpeta_de() { xdg-user-dir "$1" 2>/dev/null || echo "$HOME/$2"; }
tiene() { [[ ,$OPCIONES, == *",$1,"* ]]; }
interfaz() { qs -c escritorio ipc call grabar "$@"; }
# Un nombre que no existe todavia: "x.png", "x 2.png"...
libre() { local r=$1.$2 n=2; while [ -e "$r" ]; do r="$1 $n.$2"; n=$((n + 1)); done; echo "$r"; }
# La camara encima del video. $1: "x y ancho" de la zona en % del video (con el portal, la seccion es solo una parte).
camara() {
    local lado x=0 y=0 w=100 h=100
    case $OPCIONES in *camara:derecha*) lado=end ;; *camara:izquierda*) lado=start ;; *) return ;; esac
    [ -n "$1" ] && read -r x y w h <<< "$1"
    local d; d=$(gpu-screen-recorder --list-v4l2-devices 2>/dev/null | head -n 1 | cut -d'|' -f1); [ -n "$d" ] || return
    [ $lado = end ] && x=$((x + w - 2)) || x=$((x + 2))
    echo "|v4l2:$d;x=$x%;y=$((y + h - 2))%;halign=$lado;valign=end;width=$((w * 22 / 100))%;height=$((h * 30 / 100))%"
}

case $1 in
empezar)
    systemctl --user --quiet is-active $UNIDAD && exit 0
    systemd-run --user --quiet --collect --unit=$UNIDAD -p KillSignal=SIGINT -p TimeoutStopSec=30 \
        -E WAYLAND_DISPLAY="$WAYLAND_DISPLAY" -E NIRI_SOCKET="$NIRI_SOCKET" -E OPCIONES="$4" "$YO" correr "$2" "$3" ;;
pausa)
    # La senal es solo para el grabador: al guion lo mataria.
    pkill -USR2 -P "$(systemctl --user show -P MainPID $UNIDAD)" -f gpu-screen-recorder || exit 1
    jq -c --argjson t "$(date +%s.%N)" 'if .pausado > 0 then .perdido += $t - .pausado | .pausado = 0 else .pausado = $t end' "$ESTADO" > "$ESTADO.n" && mv "$ESTADO.n" "$ESTADO" ;;
repetir)
    if [ -z "$2" ]; then systemctl --user --quiet is-active $REPITE && systemctl --user stop $REPITE; exit 0; fi
    systemctl --user --quiet is-active $REPITE && exit 0
    systemd-run --user --quiet --collect --unit=$REPITE -p KillSignal=SIGINT -p TimeoutStopSec=5 \
        -E WAYLAND_DISPLAY="$WAYLAND_DISPLAY" -E NIRI_SOCKET="$NIRI_SOCKET" -E OPCIONES="$4" "$YO" repitiendo "$2" "$3" ;;
repitiendo)
    que=${2#pantalla:}
    tiene privado && { (umask 077; printf %s "$que" > "$XDG_RUNTIME_DIR/escritorio-grabar-pantalla"); que=portal; }
    carpeta=$(carpeta_de VIDEOS Videos); mkdir -p "$carpeta"
    exec gpu-screen-recorder -w "$que" -k h264 -ac aac -f 60 -cursor "$(tiene sinpuntero && echo no || echo yes)" ${3:+-a "$3"} -c mp4 -r 30 -sc "$YO" -v no -o "$carpeta" ;;
ultimos)
    systemctl --user --quiet is-active $REPITE && systemctl --user kill -s USR1 $REPITE \
        || notify-send -a Grabar "No hay nada que guardar" "La repetición no está activa" ;;
/*)     # lo llama gpu-screen-recorder al guardar la repeticion: <archivo> replay
    archivo=$(libre "$(dirname "$1")/Ultimos 30 s $(date '+%Y-%m-%d %H-%M-%S')" mp4)
    mv "$1" "$archivo" && systemd-run --user --quiet --collect -E OPCIONES="$OPCIONES" "$YO" aviso "$archivo" "" ;;
ventana)
    id=$2; [ -n "$id" ] || id=$(niri msg --json pick-window | jq -r '.id // empty'); [ -n "$id" ] || exit 0
    find "$XDG_RUNTIME_DIR" -maxdepth 1 -name 'escritorio-ventana-*.png' -mmin +60 -delete
    foto="$XDG_RUNTIME_DIR/escritorio-ventana-$(date +%s%N).png"
    niri msg action screenshot-window --id "$id" --send-notification false --path "$foto"
    # niri contesta antes de terminar de escribirla.
    for _ in $(seq 40); do sleep 0.1; [ "$(tail -c 8 "$foto" 2>/dev/null | head -c 4)" = IEND ] && { interfaz editar "$foto"; exit; }; done
    notify-send -a Captura -u critical "No se pudo capturar la ventana" ;;
listo)
    guardar=$2 copiar=$3 otro=$4 carpeta=$5 nombre=$6 formato=$7 qr=$8; shift 8
    foto="$1.png"; capas=(); borrar=("$foto")
    # Cada pantalla que toca la seccion entrega su pedazo, con un sobrante que se corta.
    while [ $# -ge 3 ]; do capas+=("(" "$1" -crop "$2" +repage -repage "$3" ")"); borrar+=("$1"); shift 3; done
    magick -background none "${capas[@]}" -layers merge +repage -define png:compression-level=3 "$foto"
    trap 'rm -f "${borrar[@]}"' EXIT
    falla() { notify-send -a Captura -u critical "$1" "$2"; exit 1; }
    [ -s "$foto" ] || falla "No se pudo tomar la captura"
    if [ "$otro" = leer ]; then
        idiomas=$(tesseract --list-langs 2>/dev/null | grep -xE 'spa|eng' | sort -r | paste -sd+)
        letras=$(tesseract "$foto" - ${idiomas:+-l "$idiomas"} 2>/dev/null | sed -e 's/\f//g' | sed -e '/./,$!d')
        [ -n "$letras" ] || falla "No encontré texto en la captura"
        printf %s "$letras" | wl-copy; notify-send -a Captura "Texto copiado" "$(head -c 300 <<< "$letras")"; exit 0
    fi
    [ -n "$carpeta" ] && carpeta=${carpeta/#\~/$HOME} || carpeta="$(carpeta_de PICTURES Pictures)/Screenshots"
    nombre=$(date "+$nombre" | tr / -); archivo=""
    if [ "$otro" = como ]; then
        archivo=$(python3 "$(dirname "$YO")/guardar_como.py" "$carpeta" "$nombre.$formato") || exit 1
        case ${archivo,,} in *.png | *.jpg | *.jpeg | *.webp) ;; *) archivo="$archivo.$formato" ;; esac
    elif [ -n "$guardar" ]; then
        mkdir -p "$carpeta" && archivo=$(libre "$carpeta/$nombre" "$formato") || falla "No se pudo guardar" "$carpeta"
    fi
    [ -n "$copiar" ] && wl-copy -t image/png < "$foto"
    if [ -n "$archivo" ]; then
        case ${archivo,,} in *.png) cp "$foto" "$archivo" ;; *) magick "$foto" -background white -flatten -quality 92 "$archivo" ;; esac || falla "No se pudo guardar" "$archivo"
    fi
    # Sin guardar, el aviso usa una copia para poder editarla; se borra cuando el aviso se va.
    [ -n "$archivo" ] || { archivo="$XDG_RUNTIME_DIR/escritorio-copia-$$.png"; cp "$foto" "$archivo"; }
    codigo=""; [ -n "$qr" ] && codigo=$(timeout 5 zbarimg -q --raw "$foto" 2>/dev/null | head -n 1)
    setsid "$YO" avisofoto "$archivo" "$copiar" "$codigo" > /dev/null 2>&1 & ;;
avisofoto)
    que=(-A editar=Editar); titulo="Captura copiada"; cuerpo=""; temporal=1
    [[ $2 == */escritorio-copia-* ]] || { temporal=""; que+=(-A carpeta=Carpeta); cuerpo=$(basename "$2"); [ -n "$3" ] && titulo="Captura guardada y copiada" || titulo="Captura guardada"; }
    # Un codigo QR puede traer cualquier cosa: solo se abre si es una pagina, y siempre se ve antes.
    [ -n "$4" ] && { cuerpo="Código QR: ${4:0:200}"; [[ $4 =~ ^https?:// ]] && que=(-A abrir="Abrir enlace" "${que[@]}") || que=(-A codigo="Copiar código" "${que[@]}"); }
    r=$(timeout 600 notify-send -a Captura -h "string:image-path:file://$2" "${que[@]}" "$titulo" "$cuerpo")
    case $r in
        editar) interfaz editar "$2"; [ -n "$temporal" ] && sleep 5 ;;      # le da tiempo de leerla
        carpeta) xdg-open "$(dirname "$2")" ;;
        abrir) xdg-open "$4" ;;
        codigo) printf %s "$4" | wl-copy ;;
    esac
    [ -n "$temporal" ] && rm -f "$2" ;;
cortar)
    base="${2%.*} (recorte)"; archivo=$(libre "$base" "$5")
    if [ "$5" = gif ]; then     # 12 cuadros por segundo y 960 de ancho: mas grande casi nadie lo acepta
        ffmpeg -nostdin -v error -ss "$3" -to "$4" -i "$2" -vf "fps=12,scale='min(960,iw)':-2:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" "$archivo"
    else    # se vuelve a codificar: copiando solo se puede cortar cada varios segundos
        cortar=(ffmpeg -nostdin -v error -y -ss "$3" -to "$4" -i "$2" -map 0 -c:a aac -movflags +faststart)
        "${cortar[@]}" -c:v h264_nvenc -preset p5 -cq 20 "$archivo" 2>/dev/null || "${cortar[@]}" -c:v libx264 -crf 18 -preset veryfast "$archivo"
    fi || { rm -f "$archivo"; notify-send -a Grabar -u critical "No se pudo recortar" "$(basename "$2")"; exit 1; }
    r=$(timeout 600 notify-send -a Grabar -A ver=Ver -A carpeta=Carpeta "Recorte guardado" "$(basename "$archivo")")
    case $r in ver) xdg-open "$archivo" ;; carpeta) xdg-open "$(dirname "$archivo")" ;; esac ;;
foto)
    accion() { niri msg action "$@"; }
    case $2 in
        pantalla:*)     # niri solo captura la pantalla con foco: se cambia y se regresa
            antes=$(niri msg --json focused-output | jq -r .name)
            [ "$antes" != "${2#*:}" ] && accion focus-monitor "${2#*:}"
            accion screenshot-screen --show-pointer false
            [ "$antes" != "${2#*:}" ] && accion focus-monitor "$antes" ;;
        ventana)
            id=$(niri msg --json pick-window | jq -r '.id // empty')
            [ -n "$id" ] && accion screenshot-window --id "$id" ;;
    esac ;;
detener)
    systemctl --user stop $UNIDAD ;;
estado)
    systemctl --user --quiet is-active $UNIDAD && [ -s "$ESTADO" ] || { echo null; exit 0; }
    # Empieza a contar cuando existe el archivo: antes se esta eligiendo la ventana.
    desde=$(stat -c %W "$(jq -r .archivo "$ESTADO")" 2>/dev/null || echo 0)
    jq -c --argjson d "$desde" '. + {desde: $d}' "$ESTADO" ;;
correr)
    trap : INT TERM         # systemd le avisa a todos; este se queda a despedir
    trap 'rm -f "$ESTADO"' EXIT
    carpeta=$(carpeta_de VIDEOS Videos); mkdir -p "$carpeta"
    archivo="$carpeta/Grabacion $(date '+%Y-%m-%d %H-%M-%S').mp4"
    geometria=""
    case $2 in
        pantalla:*) que=(-w "${2#*:}") ;;
        ventana) que=(-w portal) ;;
        seccion:*) geometria=${2#*:} ;;
    esac
    [ -n "$geometria" ] && que=(-w region -region "$geometria")
    recorte=""; zona=""
    if tiene privado && [ "$2" != ventana ]; then
        puerto=${2#pantalla:}
        [ -n "$geometria" ] && read -r puerto recorte zona < <(niri msg --json outputs | "$YO" recorte "$geometria")
        # Le dice a portal.py cual ya se eligio, para que no vuelva a preguntar. Lo borra al leerlo.
        (umask 077; printf %s "$puerto" > "$XDG_RUNTIME_DIR/escritorio-grabar-pantalla")
        que=(-w portal)
    fi
    jq -nc --arg q "$2" --arg g "$geometria" --arg a "$archivo" '{que: $q, geometria: $g, archivo: $a, pausado: 0, perdido: 0}' > "$ESTADO"
    errores=$(mktemp); trap 'rm -f "$ESTADO" "$errores"' EXIT
    que[1]+=$(camara "$zona")
    gpu-screen-recorder "${que[@]}" -cursor "$(tiene sinpuntero && echo no || echo yes)" -k h264 -ac aac -f 60 ${3:+-a "$3"} -o "$archivo" 2> "$errores" &
    pid=$!
    # `wait` regresa al llegar la senal: se espera a que de verdad termine de escribir el archivo.
    while kill -0 $pid 2>/dev/null; do wait $pid; codigo=$?; done
    cat "$errores" >&2
    if [ -s "$archivo" ]; then aviso=("$YO" aviso "$archivo" "$recorte")
    elif [[ ${que[1]} == portal* ]] && [ "$codigo" = 60 ]; then exit 0      # cancelo en el dialogo
    else aviso=(notify-send -a Grabar -u critical "No se pudo grabar" "$(grep -i error "$errores" | tail -n 1)"); fi
    # Aparte: el aviso espera un clic y el servicio ya debe terminar.
    systemd-run --user --quiet --collect -E OPCIONES="$OPCIONES" "${aviso[@]}" ;;
recorte)    # recorte WxH+X+Y < salidas de niri: "<puerto> <filtro crop de ffmpeg> <x y ancho alto en %>", de la pantalla donde esta el centro
    IFS='x+' read -r w h x y <<< "$2"
    jq -r --argjson w "$w" --argjson h "$h" --argjson x "$x" --argjson y "$y" '
        [.[] | select(.logical)] | (map(select(.logical | $x + $w/2 >= .x and $x + $w/2 < .x + .width and $y + $h/2 >= .y and $y + $h/2 < .y + .height))[0] // .[0])
        | .name as $n | .logical as $l
        | ([$x - $l.x, 0] | max) as $a | ([$y - $l.y, 0] | max) as $b
        | ([$x + $w - $l.x, $l.width] | min) as $c | ([$y + $h - $l.y, $l.height] | min) as $d
        | "\($n) crop=trunc(iw*\($c - $a)/\($l.width)/2)*2:trunc(ih*\($d - $b)/\($l.height)/2)*2:trunc(iw*\($a)/\($l.width)/2)*2:trunc(ih*\($b)/\($l.height)/2)*2 \($a * 100 / $l.width | ceil) \($b * 100 / $l.height | ceil) \(($c - $a) * 100 / $l.width | floor) \(($d - $b) * 100 / $l.height | floor)"' ;;
aviso)
    # Se graba en trozos para no perder nada si se corta; WhatsApp y YouTube piden un MP4 normal.
    # Va aqui y no en `correr` porque el servicio tiene un limite de tiempo para detenerse.
    normal="$(dirname "$2")/.$(basename "$2" .mp4).tmp.mp4"
    como=(-c copy); titulo="Grabación guardada"
    if [ -n "$3" ]; then
        como=(-vf "$3" -c:a copy -c:v h264_nvenc -preset p5 -cq 20)
        ffmpeg -nostdin -v error -i "$2" -vf "$3" -frames:v 1 -c:v h264_nvenc -f null - 2>/dev/null || como=(-vf "$3" -c:a copy -c:v libx264 -crf 18 -preset veryfast)
    fi
    if ffmpeg -nostdin -v error -y -i "$2" -map 0 "${como[@]}" -movflags +faststart "$normal"; then mv -f "$normal" "$2"
    else rm -f "$normal"; [ -n "$3" ] && titulo="No se pudo recortar: se guardó la pantalla completa"; fi
    r=$(timeout 600 notify-send -a Grabar -A ver=Ver $(tiene recortar && echo "-A recortar=Recortar") -A carpeta=Carpeta "$titulo" "$(basename "$2")")
    case $r in recortar) interfaz recortar "$2" ;; ver) xdg-open "$2" ;; carpeta) xdg-open "$(dirname "$2")" ;; esac ;;
esac
