#!/bin/bash
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"

apply_wallpaper() {
    local path="$1"
    for monitor in $(hyprctl monitors -j | python3 -c "import json,sys; print('\n'.join(m['name'] for m in json.load(sys.stdin)))"); do
        hyprctl hyprpaper wallpaper "$monitor,$path" &>/dev/null
    done
}

selected=$(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | sort | while read -r f; do basename "$f"; done | rofi -dmenu -fade-in 150 -theme "$HOME/.config/rofi/powermenu.rasi" -p "󰸉  " -l 10 -i)

[[ -z "$selected" ]] && exit 0

path="$WALLPAPER_DIR/$selected"
apply_wallpaper "$path"
sed -i "s|^    path = .*|    path = ${path}|" "$HOME/.config/hypr/hyprlock.conf"
sed -i "s|^    path = .*|    path = ${path}|" "$HOME/.config/hypr/hyprpaper.conf"

# Generar paleta con pywal y aplicarla al sistema
if command -v wal &>/dev/null; then
    wal -i "$path" -n -q
    ~/.config/hypr/wal-apply.sh &
fi
