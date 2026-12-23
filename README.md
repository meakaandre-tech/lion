# lion

A light Catppuccin Mocha Hyprland rice for Arch and CachyOS, installed with one command. Kept small for gaming.

- **Hyprland** (0.55+ Lua config, split into `~/.config/hypr/conf/*.lua`): rounded windows, mauve→blue borders, blur, spring animations
- **Waybar** as a macOS-style menu bar: full width, thin, see-through with blur; logo (power menu) + app name + workspace dots on the left, CPU, RAM, battery, Bluetooth, Wi-Fi, brightness, volume and the clock on the right
- **Rofi** launcher, **Mako** notifications, **Foot** terminal (JetBrains Mono Nerd Font), **hyprlock** lock screen, **hypridle**
- **ly** as the login screen
- GTK apps in dark Adwaita (adw-gtk3) with Papirus icons; three NASA wallpapers downloaded at install

## Low RAM for gaming

- No tray applets running all the time: Wi-Fi (`nmtui`), Bluetooth (Blueman), volume (pavucontrol) and `btop` only open when you click them in the bar
- Wallpaper is `swaybg`; the terminal is a `foot` server, so new terminals cost almost nothing
- **SUPER + G — gaming mode:** turns off blur, shadows, animations, gaps and rounding, and closes the bar and notifications. Press it again to bring everything back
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
3. copies the configs into `~/.config` (`hypr`, `waybar`, `rofi`, `mako`, `foot`); anything already there is moved to `~/.local/share/lion-backup/<date>/`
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
| Super + Escape, or click the logo | Power menu (right-click the logo: app launcher) |
| Super + N | Dismiss notifications |
| Print / Shift + Print / Super + Shift + P | Screenshot area / screen / area (saved to ~/Pictures/Screenshots and copied) |
| Super + Shift + R | Reload config |
| Super + Shift + E | Log out |

## Changing things

- Colours: `~/.config/hypr/conf/mocha.lua` (Hyprland), `~/.config/waybar/style.css`, `~/.config/rofi/config.rasi`, `~/.config/mako/config`, `~/.config/foot/foot.ini`
- Screen scale: `~/.config/hypr/conf/monitors.lua`
- Keys: `~/.config/hypr/conf/binds.lua`; startup apps: `conf/autostart.lua`; window rules: `conf/rules.lua`
- Wallpaper: put an image path first in `~/.config/hypr/scripts/wallpaper.sh`

## Undo

- Configs: the previous ones are in `~/.local/share/lion-backup/<date>/`
- Removed packages don't come back by themselves: reinstall them with pacman (e.g. `sudo pacman -S plasma-meta`), or boot your snapper snapshot

## Credits

- Colours: [Catppuccin](https://catppuccin.com/) Mocha
- Hyprland config layout based on Hyprland's example `hyprland.lua`
- N159: ESA/Webb, NASA & CSA, E. Sabbi, M. Zamani (ESA/Webb); Acknowledgement: M. H. Özsaraç — [nasa.gov/image-article/webb-sees-turbulent-star-nursery](https://www.nasa.gov/image-article/webb-sees-turbulent-star-nursery/)
- Other NASA images: [one](https://www.nasa.gov/wp-content/uploads/2026/12/55689088597-268d47a2b4-o.jpg), [two](https://www.nasa.gov/wp-content/uploads/2026/10/full-res-for-display.png). Downloaded from nasa.gov by `install.sh`, not stored here.
