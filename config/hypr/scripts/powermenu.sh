#!/bin/sh
# SUPER + Escape: lock / log out / sleep / restart / shut down
choice=$(printf '  Lock\n󰍃  Log out\n󰤄  Sleep\n  Restart\n  Shut down\n' | rofi -dmenu -i -p "Power" -theme-str 'window { width: 280px; } listview { lines: 5; }')
case "$choice" in
    *Lock)       loginctl lock-session ;;
    *"Log out")  hyprctl dispatch 'hl.dsp.exit()' ;;
    *Sleep)      systemctl suspend ;;
    *Restart)    systemctl reboot ;;
    *"Shut down") systemctl poweroff ;;
esac
