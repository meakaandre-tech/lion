# lion

A Catppuccin Hyprland desktop for Arch and CachyOS, installed with one command, using the **[Noctalia](https://github.com/noctalia-dev/noctalia)** shell.

- **Hyprland** (0.55+ Lua config, split into `~/.config/hypr/conf/*.lua`): rounded windows, mauve→blue borders, blur, quick animations
- **Noctalia** does the rest, in its Catppuccin palette:
  - full-width top bar: launcher and the active app on the left, numbered workspaces in the middle (only the current one and ones in use), Wi-Fi, Bluetooth, volume, brightness, battery, **Update Lion** (↻), Control Center, clock and session menu on the right, each with its own dropdown panel
  - app launcher, Control Center, notifications, volume / brightness popup (lower middle, like macOS), lock screen, idle lock, wallpaper, window switcher, screenshots
  - its own **Settings** window (Super + ,) to change the bar, colours, popups and more without editing files
- **Foot** terminal, **Thunar** files, **ly** login screen
- three NASA wallpapers downloaded at install

## Gaming

**Super + G — gaming mode:** turns off blur, shadows, animations, gaps and rounding, and closes Noctalia to free its RAM. Press it again to bring everything back.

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

1. installs Hyprland, Noctalia and the rest
2. removes MacShell and the Lion theme if an earlier version of this repo installed them
3. copies the configs into `~/.config` (`hypr`, `foot`, `noctalia`); anything already there is moved to `~/.local/share/lion-backup/<date>/`
4. **removes the old desktops**: KDE Plasma and its apps, GNOME, Xfce, LXQt, Cinnamon, MATE, Budgie, Deepin, other window managers, their bars and notification daemons, other login managers (SDDM, Plasma Login Manager, GDM, LightDM, greetd), CachyOS's desktop packages (`cachyos-kde-settings`, …), the earlier versions' Waybar / Rofi / Mako / Quickshell, plus anything only they used. It lists everything and asks you to type `yes` first. Network, audio, Bluetooth, graphics, firmware, kernels (incl. `linux-cachyos*`), Limine / snapper, paru / yay, fish / zsh, Steam / gamemode and CachyOS's system packages are protected. Old config folders are moved to the backup, not deleted
5. sets ly as the login screen

Options: `--dry-run` (change nothing), `--yes` (don't ask before removing), `--keep-old` (install, remove nothing, leave the login screen alone).

On CachyOS with btrfs, take a snapshot first so you can boot back from the Limine menu: `sudo snapper -c root create -d "before lion"`.

## Updating

Click **↻ Update Lion** in the bar (or run `sh ~/.config/hypr/scripts/update-lion.sh`). It pulls the latest version, copies the new configs in (your current ones go to `~/.local/share/lion-backup/<date>/` first), reloads Hyprland and restarts Noctalia. Notifications show progress, the new version number and what changed. Log: `~/.cache/lion-update.log`.

Note: an update replaces `~/.config/noctalia/config.toml`. Changes you make in Noctalia's Settings window are stored separately and are kept.

## Keys

| Keys | Action |
|---|---|
| Super + Return / Super + Tab | Terminal (foot) |
| Super + Space / Super + D | App launcher |
| Super + C | Control Center |
| Super + , | Noctalia settings |
| Super + E | Files (Thunar) |
| Alt + Tab | Window switcher |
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
| Super + Escape | Session menu (lock, log out, sleep, restart, shut down) |
| Super + N | Dismiss notifications |
| Print / Shift + Print / Super + Shift + P | Screenshot area / screen / area |
| Super + Shift + R | Reload Hyprland config |
| Super + Shift + E | Log out |

## Changing things

- Bar, colours, popups, idle, wallpaper: Noctalia's **Settings** (Super + ,), or `~/.config/noctalia/config.toml` ([docs](https://docs.noctalia.dev))
- Window colours: `~/.config/hypr/conf/mocha.lua`; screen scale: `conf/monitors.lua`; keys: `conf/binds.lua`; startup apps: `conf/autostart.lua`; window rules: `conf/rules.lua`
- Terminal: `~/.config/foot/foot.ini`

## Undo

- Configs: the previous ones are in `~/.local/share/lion-backup/<date>/`
- Removed packages don't come back by themselves: reinstall them with pacman (e.g. `sudo pacman -S plasma-meta`), or boot your snapper snapshot

## Credits

- [Noctalia](https://github.com/noctalia-dev/noctalia) shell; its Hyprland settings follow Noctalia's Hyprland guide
- Colours: [Catppuccin](https://catppuccin.com/) Mocha
- N159: ESA/Webb, NASA & CSA, E. Sabbi, M. Zamani (ESA/Webb); Acknowledgement: M. H. Özsaraç — [nasa.gov/image-article/webb-sees-turbulent-star-nursery](https://www.nasa.gov/image-article/webb-sees-turbulent-star-nursery/)
- Other NASA images: [one](https://www.nasa.gov/wp-content/uploads/2026/12/55689088597-268d47a2b4-o.jpg), [two](https://www.nasa.gov/wp-content/uploads/2026/10/full-res-for-display.png). Downloaded from nasa.gov by `install.sh`, not stored here.
