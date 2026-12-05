#!/bin/bash
# Cambia el volumen (up|down|mute) y muestra un popup con el valor.
# El hint "synchronous" hace que cada aviso reemplace al anterior.
SINK="@DEFAULT_AUDIO_SINK@"

case "$1" in
    up)   wpctl set-volume -l 1 "$SINK" 5%+ ;;
    down) wpctl set-volume "$SINK" 5%- ;;
    mute) wpctl set-mute "$SINK" toggle ;;
esac
pkill -RTMIN+7 waybar

MUTED=$(wpctl get-volume "$SINK" 2>/dev/null | grep -c MUTED)
VOL=$(wpctl get-volume "$SINK" 2>/dev/null | awk '{printf "%d", $2 * 100}')

if [[ "$MUTED" -gt 0 ]]; then
    notify-send -t 1200 \
        -h string:x-canonical-private-synchronous:volume \
        -h int:value:0 \
        "Volume" "Muted 󰝟"
else
    notify-send -t 1200 \
        -h string:x-canonical-private-synchronous:volume \
        -h int:value:"$VOL" \
        "Volume" "${VOL}%"
fi
