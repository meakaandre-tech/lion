# lion

A light Catppuccin Mocha Hyprland rice for Arch and CachyOS, installed with one command. Kept small for gaming.

- **Hyprland** (0.55+ Lua config, split into `~/.config/hypr/conf/*.lua`): rounded windows, mauve→blue borders, blur, spring animations
- **A macOS-style menu bar** (Quickshell, `~/.config/quickshell/macbar`): full width, thin, see-through with blur, with real dropdown menus
  - left: **logo menu** (About This Computer, Software Update…, Force Quit…, Sleep / Restart… / Shut Down…, Lock Screen, Log Out), **app menu** (bold app name: open apps, new terminal, Hide / Quit app), **Window** (float, zoom, full screen, move to workspace, close), **Go** (Home, Downloads, Pictures, Screenshots, workspaces), workspace numbers
  - right: **battery** (source, time left, power mode, gaming mode), **Wi-Fi** (on/off, nearby networks, click to join), **Bluetooth** (on/off, paired devices, click to connect), **Spotlight** (Rofi), **Control Center** (Wi-Fi, Bluetooth, Do Not Disturb and Gaming Mode tiles, brightness and volume sliders, Now Playing), **clock** (calendar)
  - Apple-style **volume / brightness popup**: the square in the lower middle with an icon and 16 blocks
  - no app menus like File / Edit: Wayland apps don't share those
- **Rofi** launcher, **Mako** notifications, **Foot** terminal (JetBrains Mono Nerd Font), **hyprlock** lock screen, **hypridle**
- **ly** as the login screen
- GTK apps in dark Adwaita (adw-gtk3) with Papirus icons; three NASA wallpapers downloaded at install

## Low RAM for gaming

- No tray applets or background services: the bar reads Wi-Fi and Bluetooth with `nmcli` / `bluetoothctl` every 5 seconds, and network and device lists only load while their menu is open
- Wallpaper is `swaybg`; the terminal is a `foot` server, so new terminals cost almost nothing
- **SUPER + G — gaming mode:** turns off blur, shadows, animations, gaps and rounding, and closes the menu bar and notifications. Press it again to bring everything back
- Games that block idle (Steam, mpv, browsers playing video) stop the dim / lock / sleep timers while they run

## Install (Arch or CachyOS, any desktop)

From a text console (Ctrl+Alt+F3; on a Framework laptop Ctrl+Alt+Fn+F3), not inside the desktop it's about to remove:

```sh
git clone https://github.com/meakaandre-tech/lion
bash lion/install.sh --dry-run    # see what it would install and remove first (fine from fish too)
bash lion/install.sh
sudo reboot
```

Pick **Hyprland** (not "uwsm-managed") in ly.

It asks for sudo, then:

1. installs Hyprland and the rice's packages
2. removes MacShell and the Lion theme if an earlier version of this repo installed them
3. copies the configs into `~/.config` (`hypr`, `quickshell/macbar`, `rofi`, `mako`, `foot`); anything already there is moved to `~/.local/share/lion-backup/<date>/`
4. **removes the old desktops**: KDE Plasma and its apps, GNOME, Xfce, LXQt, Cinnamon, MATE, Budgie, Deepin, other window managers, their bars and notification daemons, other login managers (SDDM, Plasma Login Manager, GDM, LightDM, greetd), CachyOS's desktop packages (`cachyos-kde-settings`, …), plus anything only they used. It lists everything and asks you to type `yes` first. Network, audio, Bluetooth, graphics, firmware, kernels (incl. `linux-cachyos*`), Limine / snapper, paru / yay, fish / zsh, Steam / gamemode and CachyOS's system packages are protected. Old config folders are moved to the backup, not deleted
5. sets ly as the login screen

Options: `--dry-run` (change nothing), `--yes` (don't ask before removing), `--keep-old` (install the rice, remove nothing, leave the login screen alone).

On CachyOS with btrfs, take a snapshot first so you can boot back from the Limine menu: `sudo snapper -c root create -d "before rice"`.

## Keys

| Keys | Action |
|---|---|
| Super + Return / Super + Tab | Terminal (foot) |
| Super + Space / Super + D | App launcher (Rofi) |
| Super + E | Files (Thunar) |
| Super + Q | Close window |
| Super + V | Float / tile window |
| Super + F / Super + Shift + F | Maximise / fullscreen |
| Super + arrows | Move focus |
| Super + 1–0 / Super + Shift + 1–0 | Go to / move window to workspace |
| Super + S / Super + Shift + S | Scratchpad / send window to it |
| Super + left-drag / right-drag | Move / resize window |
| 3-finger swipe | Switch workspace |
| Super + G | Gaming mode on/off |
| Super + L | Lock |
| Super + Escape | Power menu |
| Super + N | Dismiss notifications |
| Print / Shift + Print / Super + Shift + P | Screenshot area / screen / area (saved to ~/Pictures/Screenshots and copied) |
| Super + Shift + R | Reload config |
| Super + Shift + E | Log out |

## Changing things

- Colours: `~/.config/hypr/conf/mocha.lua` (Hyprland), the top of `~/.config/quickshell/macbar/shell.qml` (menu bar), `~/.config/rofi/config.rasi`, `~/.config/mako/config`, `~/.config/foot/foot.ini`
- Screen scale: `~/.config/hypr/conf/monitors.lua`
- Keys: `~/.config/hypr/conf/binds.lua`; startup apps: `conf/autostart.lua`; window rules: `conf/rules.lua`
- Wallpaper: put an image path first in `~/.config/hypr/scripts/wallpaper.sh`

## Updating

Logo menu → **Update Lion…** (or run `sh ~/.config/hypr/scripts/update-lion.sh`). It runs in the background and tells you with notifications. It pulls the latest version, copies the new configs in (your current ones go to `~/.local/share/lion-backup/<date>/` first), reloads Hyprland and restarts the bar. If an update also changes `install.sh`, the notification tells you to run `bash ~/lion/install.sh --keep-old`. Log: `~/.cache/lion-update.log`.

**Software Update…** in the same menu updates the system (`sudo pacman -Syu`).

## Undo

- Configs: the previous ones are in `~/.local/share/lion-backup/<date>/`
- Removed packages don't come back by themselves: reinstall them with pacman (e.g. `sudo pacman -S plasma-meta`), or boot your snapper snapshot

## Credits

- Colours: [Catppuccin](https://catppuccin.com/) Mocha
- Hyprland config layout based on Hyprland's example `hyprland.lua`
- N159: ESA/Webb, NASA & CSA, E. Sabbi, M. Zamani (ESA/Webb); Acknowledgement: M. H. Özsaraç — [nasa.gov/image-article/webb-sees-turbulent-star-nursery](https://www.nasa.gov/image-article/webb-sees-turbulent-star-nursery/)
- Other NASA images: [one](https://www.nasa.gov/wp-content/uploads/2026/12/55689088597-268d47a2b4-o.jpg), [two](https://www.nasa.gov/wp-content/uploads/2026/10/full-res-for-display.png). Downloaded from nasa.gov by `install.sh`, not stored here.
