#!/bin/bash
entries=" Shutdown\n Reboot\n Suspend\n Log out"
selected=$(echo -e "$entries" | rofi -dmenu -fade-in 150 -theme ~/.config/rofi/powermenu.rasi -p "" -l 4)

case "$selected" in
    *Shutdown*) systemctl poweroff ;;
    *Reboot*) systemctl reboot ;;
    *Suspend*) systemctl suspend ;;
    *"Log out"*) hyprctl dispatch 'hl.dsp.exit()' 2>/dev/null | grep -q ok || hyprctl dispatch exit ;;
esac
