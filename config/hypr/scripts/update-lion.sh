#!/bin/sh
# Update Lion: pull the latest version from GitHub, copy the new configs in, reload.
# Your current configs are moved to ~/.local/share/lion-backup/<date>/ first.
# Opened from the logo menu ("Update Lion…"), or run it yourself.
set -e
REPO=$(cat "$HOME/.config/lion/repo" 2>/dev/null || echo "$HOME/lion")
BACKUP="$HOME/.local/share/lion-backup/$(date +%Y%m%d-%H%M%S)"

if [ ! -d "$REPO/.git" ]; then
    echo "Lion's folder isn't at $REPO. Downloading it there..."
    git clone https://github.com/meakaandre-tech/lion "$REPO"
fi

cd "$REPO"
old=$(git rev-parse HEAD)
git pull --ff-only
new=$(git rev-parse HEAD)

if [ "$old" = "$new" ]; then
    echo; echo "Lion is already up to date."
else
    echo; echo "What's new:"; git log --oneline "$old..$new" | sed 's/^[0-9a-f]* /  - /'
    for d in hypr rofi mako foot quickshell/macbar; do
        if [ -e "$HOME/.config/$d" ]; then mkdir -p "$BACKUP/$(dirname "$d")"; cp -R "$HOME/.config/$d" "$BACKUP/$d"; fi
        mkdir -p "$HOME/.config/$d"
        cp -R "$REPO/config/$d/." "$HOME/.config/$d/"
    done
    chmod +x "$HOME"/.config/hypr/scripts/*.sh
    hyprctl reload >/dev/null 2>&1 || true
    pkill -f "qs -c macbar" 2>/dev/null || true
    (setsid qs -c macbar >/dev/null 2>&1 &)
    pkill -x mako 2>/dev/null || true
    (setsid mako >/dev/null 2>&1 &)
    echo; echo "Updated. Old configs saved in $BACKUP"
    if ! git diff --quiet "$old" "$new" -- install.sh; then
        echo; echo "This update also changed install.sh (new packages or setup). To apply that too, run:"
        echo "  bash $REPO/install.sh --keep-old"
    fi
fi
echo; printf "Press Enter to close "; read -r _
