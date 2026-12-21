#!/usr/bin/env bash
# lion: turn an Arch or CachyOS install (KDE or anything else) into Hyprland + MacShell with the OS X Lion theme,
# and remove the other desktops / window managers and what they left behind. Logs in through its own Lion login screen
# (greetd + Quickshell: type your account name and password).
#
#   git clone https://github.com/meakaandre-tech/lion && bash lion/install.sh
#
# Options:  --dry-run    print what would be installed / removed, change nothing
#           --yes        don't ask before removing the old desktops
#           --keep-old   install everything but remove nothing (no debloat, display manager unchanged)
#
# Order matters: everything new is installed first, so removing the old desktops can't take away anything it needs.
# Old config files are moved (not deleted) to ~/.local/share/lion-backup/<date>/.
set -euo pipefail

MACSHELL_REPO=https://github.com/0-ss/MacShell
MACSHELL_COMMIT=a4144b3db29f9c075545524efc268e6f66e77ba5   # the version lion-patch.py was tested on (0.5.3)

DRY=0; YES=0; KEEP=0
for a in "$@"; do case "$a" in
    --dry-run) DRY=1 ;; --yes|-y) YES=1 ;; --keep-old) KEEP=1 ;;
    -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $a"; exit 1 ;;
esac; done

HERE=$(cd "$(dirname "$0")" && pwd)
QS="$HOME/.config/quickshell/MacShell"
HYPR="$HOME/.config/hypr"
BACKUP="$HOME/.local/share/lion-backup/$(date +%Y%m%d-%H%M%S)"
step() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
run()  { if [ "$DRY" = 1 ]; then printf '   [dry-run] %s\n' "$*"; else "$@"; fi; }
installed() { pacman -Qq "$@" 2>/dev/null || true; }

# Arch, or an Arch-based distro such as CachyOS (ID_LIKE=arch)
if ! [ -f /etc/arch-release ] && ! grep -qsE '^(ID|ID_LIKE)=.*\barch\b' /etc/os-release; then
    echo "This is for Arch Linux or an Arch-based distro (CachyOS, EndeavourOS, ...)."; exit 1
fi
command -v pacman >/dev/null || { echo "pacman not found."; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo "Run as your normal user (it asks for sudo itself), not as root."; exit 1; }
[ "$DRY" = 1 ] || sudo -v

# ───────────── 1. new packages ─────────────
step "Installing Hyprland, greetd and the basics"
NEW=(hyprland hyprpolkitagent xdg-desktop-portal-hyprland xdg-desktop-portal-gtk greetd kitty thunar
     git base-devel curl python rsync networkmanager pipewire pipewire-pulse wireplumber bluez bluez-utils)
run sudo pacman -Syu --needed --noconfirm "${NEW[@]}"
if [ "$DRY" = 0 ]; then
    v=$(pacman -Q hyprland | awk '{print $2}')
    [ "$(vercmp "$v" 0.55)" -ge 0 ] || { echo "Hyprland $v is too old: MacShell needs 0.55 or newer."; exit 1; }
fi

# ───────────── 2. base Hyprland config (only if there is none) ─────────────
step "Hyprland config"
if [ -f "$HYPR/hyprland.lua" ]; then
    echo "   keeping your $HYPR/hyprland.lua"
else
    run mkdir -p "$HYPR"
    [ "$DRY" = 1 ] || cat > "$HYPR/hyprland.lua" <<'LUA'
-- Base Hyprland config written by lion/install.sh. MacShell's installer adds its own block at the end
-- (autostart, its keybinds, blur rules); add your own settings above that block.

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    general = { gaps_in = 4, gaps_out = 10, border_size = 1 },
    decoration = {
        rounding = 6,
        blur = { enabled = true },
    },
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        touchpad = { natural_scroll = true, tap_to_click = true },
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
    },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start hyprpolkitagent")   -- password prompts for apps that need admin rights
end)

-- apps and windows (MacShell adds Spotlight on SUPER + Space, lock on SUPER + L, settings on SUPER + Z)
hl.bind("SUPER + Return",      hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + E",           hl.dsp.exec_cmd("thunar"))
hl.bind("SUPER + Q",           hl.dsp.window.close())
hl.bind("SUPER + F",           hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind("SUPER + T",           hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + SHIFT + E",   hl.dsp.exit())
for i = 1, 9 do
    hl.bind("SUPER + " .. i,   hl.dsp.focus({ workspace = tostring(i) }))
end
LUA
    [ "$DRY" = 1 ] && echo "   [dry-run] write $HYPR/hyprland.lua" || echo "   wrote $HYPR/hyprland.lua"
fi

# ───────────── 3. MacShell (pinned) ─────────────
step "MacShell"
SRC="$HOME/.cache/lion/MacShell"
if [ "$DRY" = 0 ]; then
    rm -rf "$SRC"; mkdir -p "$SRC"
    git -C "$SRC" init -q
    git -C "$SRC" fetch -q --depth 1 "$MACSHELL_REPO" "$MACSHELL_COMMIT"
    git -C "$SRC" checkout -q FETCH_HEAD
fi
# -y: answer its questions; --local: install this exact commit; no daily auto-update (it would undo the Lion patch)
run bash -c "cd '$SRC' && bash install.sh -y --local --no-gui --no-start --no-auto-update"

# ───────────── 4. Lion ─────────────
step "Lion theme"
run python3 "$HERE/lion-patch.py" "$QS"

for v in gtk-3.0 gtk-4.0; do
    d="$HOME/.config/$v"; run mkdir -p "$d"
    if [ -f "$d/gtk.css" ] && [ ! -f "$d/gtk.css.prelion" ]; then run cp "$d/gtk.css" "$d/gtk.css.prelion"; fi
    run cp "$HERE/gtk/gtk.css" "$d/gtk.css"
done
if [ "$DRY" = 0 ]; then     # plain Adwaita underneath (KDE leaves a Breeze setting behind)
    for v in gtk-3.0 gtk-4.0; do
        [ -f "$HOME/.config/$v/settings.ini" ] && { mkdir -p "$BACKUP/$v"; mv "$HOME/.config/$v/settings.ini" "$BACKUP/$v/"; }
        printf '[Settings]\ngtk-theme-name=Adwaita\ngtk-application-prefer-dark-theme=0\ngtk-font-name=Lucida Grande 13\n' > "$HOME/.config/$v/settings.ini"
    done
    gsettings set org.gnome.desktop.interface color-scheme prefer-light 2>/dev/null || true
fi

# wallpapers: three NASA images, downloaded here (not stored in the repo). All show up in MacShell's picker (Ctrl+Alt+W).
WP="$HOME/Pictures/Wallpapers"; run mkdir -p "$WP"
WALL=""
while read -r name url; do
    if [ "$DRY" = 0 ] && [ ! -s "$WP/$name" ]; then
        curl -fsSL -o "$WP/$name" "$url" || { rm -f "$WP/$name"; echo "   could not download $name"; }
    fi
    if [ -z "$WALL" ] && { [ "$DRY" = 1 ] || [ -s "$WP/$name" ]; }; then WALL="$WP/$name"; fi
done <<'LIST'
webb-n159.jpg https://www.nasa.gov/wp-content/uploads/2026/10/55604475252-31d25bf2e0-o.jpg
nasa-2026-12.jpg https://www.nasa.gov/wp-content/uploads/2026/12/55689088597-268d47a2b4-o.jpg
nasa-2026-10.png https://www.nasa.gov/wp-content/uploads/2026/10/full-res-for-display.png
LIST

# Lion settings, merged into MacShell's settings files
run python3 - "$WALL" <<'EOF'
import json, os, sys
def merge(path, vals):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    try: o = json.load(open(path))
    except Exception: o = {}
    o.update(vals); json.dump(o, open(path, "w"), indent=2)
    print("   updated", path)
h = os.path.expanduser("~")
wp = {"wallpaperPath": sys.argv[1]} if sys.argv[1] else {}
merge(f"{h}/.config/macbar/settings.json", {"lionTheme": True, "barHeight": 22, "appearanceMode": "light",
      "terminal": "kitty", "filesCmd": "thunar", **wp})
merge(f"{h}/.config/macdock/settings.json", {"cornerRadius": 0, "margin": 0, "appearanceMode": "light", **wp})
EOF

if [ "$KEEP" = 1 ]; then
    step "Done (old desktops kept). Log out and pick Hyprland."
    exit 0
fi

# ───────────── 5. debloat: other desktops, window managers, display managers, their leftovers ─────────────
step "Finding old desktops and window managers"
GROUPS_OLD=(plasma kde-applications kf6 kf5 gnome gnome-extra gnome-circle xfce4 xfce4-goodies lxqt lxde cinnamon mate mate-extra budgie deepin deepin-extra)
PKGS_OLD=(plasma-meta kde-applications-meta plasma-desktop plasma-workspace kwin sddm sddm-kcm plasma-login-manager cachyos-themes-sddm gdm lightdm lightdm-gtk-greeter lxdm ly
          xdg-desktop-portal-kde xdg-desktop-portal-gnome xdg-desktop-portal-wlr polkit-kde-agent
          sway swaybg swayidle swaylock i3-wm i3status i3lock bspwm sxhkd awesome openbox qtile river niri wayfire labwc
          dwm xmonad herbstluftwm fluxbox icewm
          waybar polybar mako dunst swaync wofi rofi rofi-wayland nwg-dock-hyprland hyprpanel aylurs-gtk-shell
          noctalia-shell dms-shell mangowc mango cosmic-session
          konsole dolphin kate ark gwenview okular spectacle discover plasma-nm plasma-pa)
# CachyOS ships each desktop's look as cachyos-<desktop>-settings (cachyos-kde-settings, cachyos-hyprland-settings, ...);
# those go, the system-wide cachyos-settings stays
CACHY_DE=$(pacman -Qq 2>/dev/null | grep -E '^cachyos-.+-settings$' | grep -vE '^cachyos-(settings|zsh-config|fish-config)$' || true)
REMOVE=$( { for g in "${GROUPS_OLD[@]}"; do pacman -Qgq "$g" 2>/dev/null || true; done; installed "${PKGS_OLD[@]}"; echo "$CACHY_DE"; } | sort -u)

# never remove what the new setup needs, even if an old desktop pulled it in as a dependency
KEEP_EXPLICIT=(hyprland quickshell greetd kitty thunar networkmanager iwd wpa_supplicant pipewire pipewire-pulse pipewire-alsa
     wireplumber bluez bluez-utils power-profiles-daemon upower polkit hyprpolkitagent mesa vulkan-radeon vulkan-intel
     linux-firmware sof-firmware xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk sudo git base-devel
     noto-fonts noto-fonts-emoji ttf-inter)
# + the base system on Arch and CachyOS: kernels, firmware, microcode, drivers, boot loader, snapshots, CachyOS's own tools
PROTECT=$( { installed "${KEEP_EXPLICIT[@]}"
             pacman -Qq 2>/dev/null | grep -E '^(linux(-cachyos.*|-lts|-zen|-hardened)?(-headers)?|linux-firmware.*|.*-ucode|nvidia.*|lib32-nvidia.*|mesa.*|lib32-mesa.*|vulkan-.*|lib32-vulkan-.*|grub|efibootmgr|limine.*|systemd-boot.*|snapper|snap-pac|btrfs-progs|btrfs-assistant|cachyos-(settings|keyring|mirrorlist|v3-mirrorlist|v4-mirrorlist|znver4-mirrorlist|rate-mirrors|hooks|zsh-config|fish-config)|chwd|cachy-update|paru|yay|fish|zsh)$' || true
           } | sort -u)
[ -n "$PROTECT" ] && run sudo pacman -D --asexplicit $PROTECT >/dev/null
REMOVE=$(comm -23 <(printf '%s\n' $REMOVE | sort -u) <(printf '%s\n' $PROTECT | sort -u) | tr '\n' ' ')

OLDCONF=()
for p in "$HOME"/.config/{kdeglobals,kdedefaults,KDE,kde.org,kwin*,k*rc,plasma*,powermanagementprofilesrc,powerdevilrc,baloo*,breezerc,akonadi*,kactivitymanagerd*,Trolltech.conf,dolphinrc,konsolerc,katerc,gnome-*,xfce4,lxqt,cinnamon,mate,sway,i3,i3status,bspwm,sxhkd,awesome,openbox,qtile,river,niri,wayfire,labwc,waybar,polybar,mako,dunst,swaync,wofi,rofi} \
         "$HOME"/.local/share/{plasma*,kwalletd,kactivitymanagerd,baloo,konsole,dolphin,kscreen,kded*,kxmlgui5,sddm}; do
    [ -e "$p" ] && OLDCONF+=("$p")
done
# a path can match two patterns (kwinrc = kwin* and k*rc): keep each once
if [ ${#OLDCONF[@]} -gt 0 ]; then mapfile -t OLDCONF < <(printf '%s\n' "${OLDCONF[@]}" | sort -u); fi

if [ -z "${REMOVE// }" ] && [ ${#OLDCONF[@]} -eq 0 ]; then
    echo "   nothing to remove"
else
    echo "Packages to remove (plus the dependencies only they use):"
    echo $REMOVE | fold -s -w 96 | sed 's/^/   /'
    [ ${#OLDCONF[@]} -gt 0 ] && { echo "Config folders to move to $BACKUP:"; printf '   %s\n' "${OLDCONF[@]/#$HOME/~}"; }
    if [ "$DRY" = 0 ] && [ "$YES" = 0 ]; then
        echo; echo "Removing packages can't be undone (you'd have to reinstall them)."
        read -r -p "Type yes to remove them: " ans </dev/tty
        [ "$ans" = yes ] || { echo "Stopped: nothing removed. Hyprland + Lion are installed; rerun with --keep-old to skip this."; exit 0; }
    fi
    if [ -n "${REMOVE// }" ]; then
        # -u: skip any target another kept package still needs, instead of failing the whole removal
        run sudo pacman -Rnsu --noconfirm $REMOVE
    fi
    ORPH=$(pacman -Qdtq 2>/dev/null || true)
    if [ -n "$ORPH" ]; then echo "   removing leftover orphans: $(echo $ORPH)"; run sudo pacman -Rns --noconfirm $ORPH; fi
    if [ ${#OLDCONF[@]} -gt 0 ]; then run mkdir -p "$BACKUP"; for p in "${OLDCONF[@]}"; do run mv "$p" "$BACKUP/"; done; fi
fi

# ───────────── 6. the Lion login screen (greetd) ─────────────
step "Installing the Lion login screen"
G=/usr/local/share/lion-greeter
run sudo install -d -m 755 "$G"
run sudo install -m 644 "$HERE/greeter/shell.qml" "$HERE/greeter/hyprland.lua" "$HERE/MacShell/lion-linen.png" "$G/"
run sudo install -m 755 "$HERE/greeter/run.sh" "$G/run.sh"
run sudo install -m 755 "$HERE/greeter/lion-greeter" /usr/local/bin/lion-greeter
run sudo install -d -m 755 -o greeter -g greeter /var/lib/lion-greeter
if [ -f /etc/greetd/config.toml ] && [ ! -f /etc/greetd/config.toml.prelion ]; then
    run sudo cp /etc/greetd/config.toml /etc/greetd/config.toml.prelion
fi
run sudo install -m 644 "$HERE/greeter/config.toml" /etc/greetd/config.toml
# whatever login manager is on now (SDDM, Plasma Login Manager, GDM, LightDM, ly on any tty) is turned off
run sudo systemctl disable display-manager.service 2>/dev/null || true
for u in sddm plasmalogin gdm lightdm lxdm ly ly@tty1 ly@tty2; do
    if systemctl is-enabled "$u.service" >/dev/null 2>&1; then run sudo systemctl disable "$u.service"; fi
done
run sudo systemctl enable greetd.service

step "Done. Reboot and log in on the Lion login screen."
echo "   If it ever fails to show: Ctrl+Alt+F2, log in, check /var/lib/lion-greeter/*.log"
echo "   Backups of old configs: $BACKUP"
