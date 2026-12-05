#!/bin/bash
# Clipboard history picker using cliphist + fuzzel.
selected=$(cliphist list | rofi -dmenu -fade-in 150 -theme ~/.config/rofi/theme.rasi -p "Clipboard: " -l 10 -i)
[[ -z "$selected" ]] && exit 0

echo "$selected" | cliphist decode | wl-copy
