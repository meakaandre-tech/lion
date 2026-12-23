#!/usr/bin/env bash
# Lion: a Catppuccin Hyprland desktop for Arch / CachyOS, using the Noctalia shell (bar, launcher, Control Center,
# notifications, volume/brightness popups, lock screen, wallpaper) + Foot, logging in with ly.
# SUPER + G (gaming mode) turns all effects off and closes Noctalia to free RAM.
#
#   git clone https://github.com/meakaandre-tech/lion && bash lion/install.sh
#
# Options:  --dry-run    print what would be installed / removed, change nothing
#           --yes        don't ask before removing the old desktops
#           --keep-old   install the rice but remove no other desktop and leave the login manager alone
#
# It also removes MacShell / the Lion theme if an earlier version of this repo installed them.
# Replaced or removed config folders are moved (not deleted) to ~/.local/share/lion-backup/<date>/.
set -euo pipefail

DRY=0; YES=0; KEEP=0
for a in "$@"; do case "$a" in
    --dry-run) DRY=1 ;; --yes|-y) YES=1 ;; --keep-old) KEEP=1 ;;
    -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $a"; exit 1 ;;
esac; done

HERE=$(cd "$(dirname "$0")" && pwd)
BACKUP="$HOME/.local/share/lion-backup/$(date +%Y%m%d-%H%M%S)"
step() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
run()  { if [ "$DRY" = 1 ]; then printf '   [dry-run] %s\n' "$*"; else "$@"; fi; }
installed() { pacman -Qq "$@" 2>/dev/null || true; }
backup() {   # move a file or folder out of the way, keeping its path under $BACKUP
    local p="$1" rel
    [ -e "$p" ] || [ -L "$p" ] || return 0
    rel="${p#"$HOME"/}"
    run mkdir -p "$BACKUP/$(dirname "$rel")"
    run mv "$p" "$BACKUP/$rel"
}

# Arch, or an Arch-based distro such as CachyOS (ID_LIKE=arch)
if ! [ -f /etc/arch-release ] && ! grep -qsE '^(ID|ID_LIKE)=.*\barch\b' /etc/os-release; then
    echo "This is for Arch Linux or an Arch-based distro (CachyOS, EndeavourOS, ...)."; exit 1
fi
command -v pacman >/dev/null || { echo "pacman not found."; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo "Run as your normal user (it asks for sudo itself), not as root."; exit 1; }
[ "$DRY" = 1 ] || sudo -v

# ───────────── 1. packages ─────────────
step "Installing Hyprland and the rice"
NEW=(hyprland noctalia xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
     foot ly fastfetch
     ttf-jetbrains-mono-nerd inter-font papirus-icon-theme adw-gtk-theme
     brightnessctl playerctl pavucontrol wl-clipboard libnotify btop thunar
     networkmanager pipewire pipewire-pulse wireplumber bluez bluez-utils git curl)
run sudo pacman -Syu --needed --noconfirm "${NEW[@]}"
if [ "$DRY" = 0 ]; then
    v=$(pacman -Q hyprland | awk '{print $2}')
    [ "$(vercmp "$v" 0.55)" -ge 0 ] || { echo "Hyprland $v is too old: this config needs 0.55 or newer (Lua config)."; exit 1; }
fi
run sudo systemctl enable NetworkManager.service bluetooth.service 2>/dev/null || true

# ───────────── 2. remove MacShell / Lion (earlier versions of this repo) ─────────────
step "Removing MacShell and the Lion theme (if present)"
if [ -x "$HOME/.local/bin/macshell-install" ]; then run bash "$HOME/.local/bin/macshell-install" --uninstall -y || true; fi
if [ "$DRY" = 0 ]; then pkill -x qs 2>/dev/null || true; fi
for p in "$HOME"/.config/{quickshell/MacShell,quickshell/MacLock,hypr-macshell,macbar,macdock,macshell,macwidgets} \
         "$HOME"/.local/share/{macshell,MacInstaller} "$HOME"/.cache/lion "$HOME"/.local/bin/macshell-*; do
    backup "$p"
done
for f in "$HOME"/.config/fontconfig/conf.d/*macshell*; do backup "$f"; done
for v in gtk-3.0 gtk-4.0; do      # Lion's GTK styling: put back what was there before
    d="$HOME/.config/$v"
    if [ -f "$d/gtk.css.prelion" ]; then run mv -f "$d/gtk.css.prelion" "$d/gtk.css"
    elif [ -f "$d/gtk.css" ] && grep -q "Lion Aqua" "$d/gtk.css"; then backup "$d/gtk.css"; fi
done
if [ -e /usr/local/share/lion-greeter ] || [ -e /usr/local/bin/lion-greeter ]; then   # Lion login screen
    run sudo rm -rf /usr/local/share/lion-greeter /usr/local/bin/lion-greeter /var/lib/lion-greeter
    if [ -f /etc/greetd/config.toml.prelion ]; then run sudo mv -f /etc/greetd/config.toml.prelion /etc/greetd/config.toml; fi
    run sudo systemctl disable greetd.service 2>/dev/null || true
fi

# ───────────── 3. configs ─────────────
step "Installing the configs"
run mkdir -p "$HOME/.config"
for d in hypr foot noctalia; do
    backup "$HOME/.config/$d"
    run cp -R "$HERE/config/$d" "$HOME/.config/$d"
done
run sed -i "s|@HOME@|$HOME|g" "$HOME/.config/noctalia/config.toml"
# configs from earlier versions of this rice (Waybar, Rofi, Mako, the Quickshell bar)
for d in waybar rofi mako quickshell/macbar; do backup "$HOME/.config/$d"; done
run chmod +x "$HOME/.config/hypr/scripts/gamemode.sh" "$HOME/.config/hypr/scripts/update-lion.sh"
# remember where this repo is, for "Update Lion…" in the logo menu
run mkdir -p "$HOME/.config/lion"
if [ "$DRY" = 0 ]; then printf '%s\n' "$HERE" > "$HOME/.config/lion/repo"; fi

# GTK: dark Adwaita (adw-gtk3) + Papirus icons, to match
for v in gtk-3.0 gtk-4.0; do
    backup "$HOME/.config/$v/settings.ini"
    run mkdir -p "$HOME/.config/$v"
    if [ "$DRY" = 0 ]; then
        printf '[Settings]\ngtk-theme-name=adw-gtk3-dark\ngtk-icon-theme-name=Papirus-Dark\ngtk-font-name=Sans 11\ngtk-application-prefer-dark-theme=1\n' \
            > "$HOME/.config/$v/settings.ini"
    fi
done
if [ "$DRY" = 0 ] && command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
    gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark 2>/dev/null || true
    gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark 2>/dev/null || true
fi

# wallpapers: three NASA images (downloaded, not stored in the repo); Noctalia shows N159 and lists the others
WP="$HOME/Pictures/Wallpapers"; run mkdir -p "$WP"
while read -r name url; do
    if [ "$DRY" = 0 ] && [ ! -s "$WP/$name" ]; then
        curl -fsSL -o "$WP/$name" "$url" || { rm -f "$WP/$name"; echo "   could not download $name"; }
    fi
done <<'LIST'
webb-n159.jpg https://www.nasa.gov/wp-content/uploads/2026/10/55604475252-31d25bf2e0-o.jpg
nasa-2026-12.jpg https://www.nasa.gov/wp-content/uploads/2026/12/55689088597-268d47a2b4-o.jpg
nasa-2026-10.png https://www.nasa.gov/wp-content/uploads/2026/10/full-res-for-display.png
LIST

if [ "$KEEP" = 1 ]; then
    step "Done (old desktops kept). Log out and pick Hyprland."
    exit 0
fi

# ───────────── 4. debloat: other desktops, window managers, display managers, their leftovers ─────────────
step "Finding old desktops and window managers"
GROUPS_OLD=(plasma kde-applications kf6 kf5 gnome gnome-extra gnome-circle xfce4 xfce4-goodies lxqt lxde cinnamon mate mate-extra budgie deepin deepin-extra)
PKGS_OLD=(plasma-meta kde-applications-meta plasma-desktop plasma-workspace kwin sddm sddm-kcm plasma-login-manager cachyos-themes-sddm
          gdm lightdm lightdm-gtk-greeter lxdm greetd
          xdg-desktop-portal-kde xdg-desktop-portal-gnome xdg-desktop-portal-wlr polkit-kde-agent
          sway swaybar swayidle swaylock i3-wm i3status i3lock bspwm sxhkd awesome openbox qtile river niri wayfire labwc
          dwm xmonad herbstluftwm fluxbox icewm
          polybar dunst swaync wofi nwg-dock-hyprland hyprpanel aylurs-gtk-shell
          noctalia-shell dms-shell mangowc mango cosmic-session awww mpvpaper waybar
          quickshell rofi mako swaybg hyprlock hypridle hyprpolkitagent grim slurp
          konsole dolphin kate ark gwenview okular spectacle discover plasma-nm plasma-pa kitty)
CACHY_DE=$(pacman -Qq 2>/dev/null | grep -E '^cachyos-.+-settings$' | grep -vE '^cachyos-(settings|zsh-config|fish-config)$' || true)
REMOVE=$( { for g in "${GROUPS_OLD[@]}"; do pacman -Qgq "$g" 2>/dev/null || true; done; installed "${PKGS_OLD[@]}"; echo "$CACHY_DE"; } | sort -u)

# never remove what the rice needs, or the base system (kernels, firmware, drivers, boot loader, snapshots, CachyOS tools)
PROTECT=$( { installed "${NEW[@]}" polkit power-profiles-daemon upower iwd wpa_supplicant pipewire-alsa sudo base-devel \
                       noto-fonts noto-fonts-emoji xdg-desktop-portal steam gamemode lib32-gamemode
             pacman -Qq 2>/dev/null | grep -E '^(linux(-cachyos.*|-lts|-zen|-hardened)?(-headers)?|linux-firmware.*|.*-ucode|nvidia.*|lib32-nvidia.*|mesa.*|lib32-mesa.*|vulkan-.*|lib32-vulkan-.*|grub|efibootmgr|limine.*|systemd-boot.*|snapper|snap-pac|btrfs-progs|btrfs-assistant|cachyos-(settings|keyring|mirrorlist|v3-mirrorlist|v4-mirrorlist|znver4-mirrorlist|rate-mirrors|hooks|zsh-config|fish-config|snapper-support)|chwd|cachy-update|paru|yay|fish|zsh)$' || true
           } | sort -u)
if [ -n "$PROTECT" ]; then
    # shellcheck disable=SC2086
    run sudo pacman -D --asexplicit $PROTECT >/dev/null
fi
# shellcheck disable=SC2086
REMOVE=$(comm -23 <(printf '%s\n' $REMOVE | sort -u) <(printf '%s\n' $PROTECT | sort -u) | tr '\n' ' ')

OLDCONF=()
for p in "$HOME"/.config/{kdeglobals,kdedefaults,KDE,kde.org,kwin*,k*rc,plasma*,powermanagementprofilesrc,powerdevilrc,baloo*,breezerc,akonadi*,kactivitymanagerd*,Trolltech.conf,dolphinrc,konsolerc,katerc,gnome-*,xfce4,lxqt,cinnamon,mate,sway,i3,i3status,bspwm,sxhkd,awesome,openbox,qtile,river,niri,wayfire,labwc,polybar,dunst,swaync,wofi,kitty} \
         "$HOME"/.local/share/{plasma*,kwalletd,kactivitymanagerd,baloo,konsole,dolphin,kscreen,kded*,kxmlgui5,sddm}; do
    [ -e "$p" ] && OLDCONF+=("$p")
done
if [ ${#OLDCONF[@]} -gt 0 ]; then mapfile -t OLDCONF < <(printf '%s\n' "${OLDCONF[@]}" | sort -u); fi

if [ -z "${REMOVE// }" ] && [ ${#OLDCONF[@]} -eq 0 ]; then
    echo "   nothing to remove"
else
    echo "Packages to remove (plus the dependencies only they use):"
    # shellcheck disable=SC2086
    echo $REMOVE | fold -s -w 96 | sed 's/^/   /'
    if [ ${#OLDCONF[@]} -gt 0 ]; then echo "Config folders to move to $BACKUP:"; printf '   %s\n' "${OLDCONF[@]/#$HOME/~}"; fi
    if [ "$DRY" = 0 ] && [ "$YES" = 0 ]; then
        echo; echo "Removing packages can't be undone (you'd have to reinstall them)."
        read -r -p "Type yes to remove them: " ans </dev/tty
        [ "$ans" = yes ] || { echo "Stopped: nothing removed. The rice is installed; rerun with --keep-old to skip this."; exit 0; }
    fi
    if [ -n "${REMOVE// }" ]; then
        # -u: skip any target another kept package still needs, instead of failing the whole removal
        # shellcheck disable=SC2086
        run sudo pacman -Rnsu --noconfirm $REMOVE
    fi
    ORPH=$(pacman -Qdtq 2>/dev/null || true)
    if [ -n "$ORPH" ]; then
        # shellcheck disable=SC2086
        echo "   removing leftover orphans: $(echo $ORPH)"
        # shellcheck disable=SC2086
        run sudo pacman -Rns --noconfirm $ORPH
    fi
    for p in "${OLDCONF[@]}"; do backup "$p"; done
fi

# ───────────── 5. ly as the login screen ─────────────
step "Login screen: ly"
run sudo systemctl disable display-manager.service 2>/dev/null || true
for u in sddm plasmalogin gdm lightdm lxdm greetd; do
    if systemctl is-enabled "$u.service" >/dev/null 2>&1; then run sudo systemctl disable "$u.service"; fi
done
if systemctl cat ly@.service >/dev/null 2>&1; then      # newer ly runs on a tty
    if ! systemctl is-enabled ly@tty2.service >/dev/null 2>&1 && ! systemctl is-enabled ly@tty1.service >/dev/null 2>&1; then
        run sudo systemctl disable getty@tty2.service 2>/dev/null || true
        run sudo systemctl enable ly@tty2.service
    fi
elif ! systemctl is-enabled ly.service >/dev/null 2>&1; then
    run sudo systemctl enable ly.service
fi

step "Done. Reboot and pick Hyprland in ly."
echo "   Old configs: $BACKUP"
