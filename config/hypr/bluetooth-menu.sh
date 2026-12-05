#!/bin/bash
# Menú de bluetooth con rofi

BT_POWER=$(bluetoothctl show 2>/dev/null | grep "Powered:" | awk '{print $2}')

if [[ "$BT_POWER" != "yes" ]]; then
    entries=" Turn on Bluetooth"
else
    entries=" Turn off Bluetooth"
    # Agregar dispositivos conocidos
    while IFS= read -r line; do
        MAC=$(echo "$line" | awk '{print $2}')
        NAME=$(echo "$line" | cut -d' ' -f3-)
        CONNECTED=$(bluetoothctl info "$MAC" 2>/dev/null | grep -c "Connected: yes")
        if [[ "$CONNECTED" -gt 0 ]]; then
            entries="$entries\n󰂱 $NAME (connected)"
        else
            entries="$entries\n󰂯 $NAME"
        fi
    done < <(bluetoothctl devices 2>/dev/null)
fi

selected=$(echo -e "$entries" | rofi -dmenu -fade-in 150 -theme ~/.config/rofi/powermenu.rasi -p "󰂯" -i)

[[ -z "$selected" ]] && exit 0

case "$selected" in
    *"Turn on Bluetooth"*)
        sudo systemctl enable --now bluetooth.service
        bluetoothctl power on
        ;;
    *"Turn off Bluetooth"*)
        bluetoothctl power off
        sudo systemctl disable --now bluetooth.service
        ;;
    *"(connected)"*)
        NAME=$(echo "$selected" | sed 's/󰂱 //; s/ (connected)//')
        MAC=$(bluetoothctl devices | grep "$NAME" | awk '{print $2}')
        bluetoothctl disconnect "$MAC"
        notify-send "Bluetooth" "Disconnected from $NAME"
        ;;
    *)
        NAME=$(echo "$selected" | sed 's/󰂯 //')
        MAC=$(bluetoothctl devices | grep "$NAME" | awk '{print $2}')
        bluetoothctl connect "$MAC" && notify-send "Bluetooth" "Connected to $NAME"
        ;;
esac

pkill -RTMIN+11 waybar
