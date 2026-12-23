#!/bin/sh
# SUPER + G: gaming mode on/off.
# On:  no blur, shadows, animations, gaps or rounding, and Noctalia (bar, notifications, wallpaper) is closed
#      to free its RAM and GPU time.
# Off: reload the normal config and start Noctalia again.
STATE="${XDG_RUNTIME_DIR:-/tmp}/hypr-gamemode"
if [ -e "$STATE" ]; then
    rm -f "$STATE"
    hyprctl reload >/dev/null
    pgrep -x noctalia >/dev/null || (setsid noctalia >/dev/null 2>&1 &)
else
    touch "$STATE"
    hyprctl eval 'hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false }, rounding = 0 }, general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })' >/dev/null
    pkill -x noctalia
fi
