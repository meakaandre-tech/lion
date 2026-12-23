#!/bin/sh
# Update Lion: pull the latest version from GitHub, copy the new configs in, reload.
# Runs in the background from the logo menu ("Update Lion…") and reports with notifications.
# Your current configs are copied to ~/.local/share/lion-backup/<date>/ first. Log: ~/.cache/lion-update.log
REPO=$(cat "$HOME/.config/lion/repo" 2>/dev/null || echo "$HOME/lion")
BACKUP="$HOME/.local/share/lion-backup/$(date +%Y%m%d-%H%M%S)"
LOG="$HOME/.cache/lion-update.log"
mkdir -p "$HOME/.cache"
exec >"$LOG" 2>&1

note() { notify-send -a "Lion" -t "${3:-5000}" "$1" "$2" 2>/dev/null || true; }
fail() { note "Lion update failed" "$1 (details: ~/.cache/lion-update.log)" 10000; exit 1; }

note "Updating Lion…" "Checking GitHub" 2000

if [ ! -d "$REPO/.git" ]; then
    git clone https://github.com/meakaandre-tech/lion "$REPO" || fail "Couldn't download Lion. Are you online?"
fi
cd "$REPO" || fail "Can't open $REPO"
old=$(git rev-parse HEAD)
git pull --ff-only || fail "Couldn't pull from GitHub. Are you online?"
new=$(git rev-parse HEAD)

if [ "$old" = "$new" ]; then
    note "Lion is up to date" "Nothing new"
    exit 0
fi

changes=$(git log --format='• %s' "$old..$new" | head -6)
for d in hypr rofi mako foot quickshell/macbar; do
    if [ -e "$HOME/.config/$d" ]; then mkdir -p "$BACKUP/$(dirname "$d")"; cp -R "$HOME/.config/$d" "$BACKUP/$d"; fi
    mkdir -p "$HOME/.config/$d"
    cp -R "$REPO/config/$d/." "$HOME/.config/$d/" || fail "Couldn't copy the new configs"
done
chmod +x "$HOME"/.config/hypr/scripts/*.sh

hyprctl reload >/dev/null 2>&1 || true
pkill -f "qs -c macbar" 2>/dev/null; (setsid qs -c macbar >/dev/null 2>&1 &)
pkill -x mako 2>/dev/null; (setsid mako >/dev/null 2>&1 &)
sleep 1   # let mako start before the final notification

extra=""
if ! git diff --quiet "$old" "$new" -- install.sh; then
    extra="
The installer changed too. To apply it: bash $REPO/install.sh --keep-old"
fi
note "Lion updated" "$changes$extra" 10000
