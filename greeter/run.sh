#!/bin/sh
# Started by the greeter's Hyprland: runs the login screen, then ends that Hyprland.
STATE="${LION_GREETER_STATE:-/var/lib/lion-greeter}"
export QT_QPA_PLATFORM=wayland
export LION_GREETER_STATE="$STATE"
# graphics fallbacks (for example: export QSG_RHI_BACKEND=opengl) can go in $STATE/env
[ -r "$STATE/env" ] && . "$STATE/env"
qs -p /usr/local/share/lion-greeter >>"$STATE/greeter.log" 2>&1
hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1 || hyprctl dispatch exit >/dev/null 2>&1
