#!/bin/sh
# SUPER + G: gaming mode on/off.
# On:  no blur, shadows, animations, gaps or rounding; the menu bar and notifications are closed (frees their RAM and GPU time).
# Off: reload the normal config and start the bar again.
STATE="${XDG_RUNTIME_DIR:-/tmp}/hypr-gamemode"
if [ -e "$STATE" ]; then
    rm -f "$STATE"
    hyprctl reload >/dev/null
    pgrep -f "qs -c macbar" >/dev/null || (qs -c macbar >/dev/null 2>&1 &)
    pgrep -x mako >/dev/null || (mako >/dev/null 2>&1 &)
    sleep 0.3; notify-send -t 2000 "Gaming mode off"
else
    touch "$STATE"
    hyprctl eval 'hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false }, rounding = 0 }, general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })' >/dev/null
    notify-send -t 1500 "Gaming mode on"; sleep 1.6
    pkill -f "qs -c macbar"; pkill -x mako
fi
