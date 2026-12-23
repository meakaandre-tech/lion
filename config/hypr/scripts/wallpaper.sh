#!/bin/sh
# Wallpaper with swaybg (tiny, no daemon config). Uses the first image found, or a plain Catppuccin colour.
for f in "$HOME/Pictures/Wallpapers/webb-n159.jpg" "$HOME/Pictures/Wallpapers/nasa-2026-12.jpg" "$HOME/Pictures/Wallpapers/nasa-2026-10.png"; do
    [ -s "$f" ] && exec swaybg -m fill -i "$f"
done
exec swaybg -c '#1e1e2e'
