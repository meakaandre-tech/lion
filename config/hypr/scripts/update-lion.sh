#!/bin/sh
# Update Lion: pull the latest version from GitHub, copy the new configs in, reload.
# Run from the bar's Update Lion button (↻). Reports with notifications.
# Your current configs are copied to ~/.local/share/lion-backup/<date>/ first. Log: ~/.cache/lion-update.log
REPO=$(cat "$HOME/.config/lion/repo" 2>/dev/null || echo "$HOME/lion")
BACKUP="$HOME/.local/share/lion-backup/$(date +%Y%m%d-%H%M%S)"
LOG="$HOME/.cache/lion-update.log"
mkdir -p "$HOME/.cache"
exec >"$LOG" 2>&1

note() { notify-send -a "Lion" -t "${3:-5000}" "$1" "$2" 2>/dev/null || true; }
fail() { note "Lion update failed" "$1 (details: ~/.cache/lion-update.log)" 10000; exit 1; }
version() { echo "1.$(git -C "$REPO" rev-list --count HEAD 2>/dev/null)"; }

note "Updating Lion…" "Checking GitHub" 2000

if [ ! -d "$REPO/.git" ]; then
    git clone https://github.com/meakaandre-tech/lion "$REPO" || fail "Couldn't download Lion. Are you online?"
fi
cd "$REPO" || fail "Can't open $REPO"
old=$(git rev-parse HEAD)
git pull --ff-only || fail "Couldn't pull from GitHub. Are you online?"
new=$(git rev-parse HEAD)

if [ "$old" = "$new" ]; then
    note "Lion $(version) is up to date" "Nothing new"
    exit 0
fi

changes=$(git log --format='• %s' "$old..$new" | head -6)
for d in hypr foot noctalia; do
    if [ -e "$HOME/.config/$d" ]; then mkdir -p "$BACKUP"; cp -R "$HOME/.config/$d" "$BACKUP/$d"; fi
    mkdir -p "$HOME/.config/$d"
    cp -R "$REPO/config/$d/." "$HOME/.config/$d/" || fail "Couldn't copy the new configs"
done
sed -i "s|@HOME@|$HOME|g" "$HOME/.config/noctalia/config.toml"
chmod +x "$HOME"/.config/hypr/scripts/*.sh

hyprctl reload >/dev/null 2>&1 || true
pkill -x noctalia 2>/dev/null; sleep 0.5; (setsid noctalia >/dev/null 2>&1 &)
sleep 2   # let Noctalia start before the final notification

extra=""
if ! git diff --quiet "$old" "$new" -- install.sh; then
    extra="
The installer changed too. To apply it: bash $REPO/install.sh --keep-old"
fi
note "Lion updated to $(version)" "$changes$extra" 10000
