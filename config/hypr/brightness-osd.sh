#!/bin/bash
# Brillo independiente por monitor: sube/baja el brillo del monitor donde está el cursor.
#   Laptop (eDP*)   -> brightnessctl
#   Externos (DDC)  -> ddcutil (requiere i2c-dev cargado)
# Uso: brightness-osd.sh up|down

STEP=5
RUN="${XDG_RUNTIME_DIR:-/tmp}/brightness"
mkdir -p "$RUN"

case "$1" in
    up|down) ;;
    *) echo "uso: $0 up|down" >&2; exit 1 ;;
esac

# Monitor bajo el cursor
read -r CX CY < <(hyprctl cursorpos | tr -d ',')
MONITOR=$(hyprctl monitors -j | python3 -c "
import json, sys
cx, cy = $CX, $CY
for m in json.load(sys.stdin):
    w, h = m['width'] / m['scale'], m['height'] / m['scale']
    if m['x'] <= cx < m['x'] + w and m['y'] <= cy < m['y'] + h:
        print(m['name']); break
")

notify() {  # $1 = porcentaje
    notify-send -t 1200 -h string:x-canonical-private-synchronous:brightness \
        -h int:value:"$1" "Brillo · $MONITOR" "$1%"
}

# ---- Pantalla de la laptop ----
if [[ "$MONITOR" == eDP* || -z "$MONITOR" ]]; then
    [[ "$1" == up ]] && brightnessctl -q set "$STEP%+" || brightnessctl -q -n2 set "$STEP%-"
    notify $(( $(brightnessctl get) * 100 / $(brightnessctl max) ))
    exit 0
fi

# ---- Monitor externo por DDC/CI ----
if ! command -v ddcutil >/dev/null; then
    notify-send -t 3000 "Brillo · $MONITOR" "Falta ddcutil: sudo pacman -S ddcutil"
    exit 1
fi

# Bus I2C del monitor (se detecta una vez y se guarda; detectar es lento)
BUS_FILE="$RUN/$MONITOR.bus"
BUS=$(cat "$BUS_FILE" 2>/dev/null)
if [[ -z "$BUS" ]]; then
    BUS=$(ddcutil detect --brief 2>/dev/null | awk -v mon="$MONITOR" '
        /I2C bus:/ { split($NF, a, "-"); bus = a[length(a)] }
        /DRM[_ ]connector:/ && $NF ~ ("-" mon "$") { print bus; exit }')
    if [[ -z "$BUS" ]]; then
        notify-send -t 3000 "Brillo · $MONITOR" "No responde por DDC/CI (¿i2c-dev cargado? ¿DDC/CI activado en el menú del monitor?)"
        exit 1
    fi
    echo "$BUS" > "$BUS_FILE"
fi

# Un solo cambio a la vez por monitor; el valor se guarda para no leerlo del monitor cada vez
exec 9>"$RUN/$MONITOR.lock"
flock -x 9
VAL_FILE="$RUN/$MONITOR.value"
CUR=$(cat "$VAL_FILE" 2>/dev/null)
if [[ -z "$CUR" ]]; then
    CUR=$(ddcutil --bus="$BUS" getvcp 10 --brief 2>/dev/null | awk '{print $4}')
    CUR=${CUR:-50}
fi

[[ "$1" == up ]] && NEW=$(( CUR + STEP )) || NEW=$(( CUR - STEP ))
(( NEW > 100 )) && NEW=100
(( NEW < 0 ))   && NEW=0
echo "$NEW" > "$VAL_FILE"
flock -u 9

notify "$NEW"
ddcutil --bus="$BUS" setvcp 10 "$NEW" --noverify >/dev/null 2>&1 || rm -f "$BUS_FILE" "$VAL_FILE"
