# lion

An OS X Lion look for Hyprland, built as a patch on top of [MacShell](https://github.com/0-ss/MacShell) (Quickshell).

- **Menu bar:** light grey gradient, 22 px, black text and logo
- **Dock:** glass shelf in perspective, icon reflections, glowing blue lights under open apps
- **Windows:** grey gradient title bars, shiny traffic lights
- **Control Center:** dark linen. **Spotlight and menus:** solid light panels
- **GTK 3 / 4:** Aqua-style buttons, title bars, sidebars, selection
- **Wallpapers:** three NASA images, downloaded at install (Webb's N159 star nursery is set)
- **Login screen:** its own Lion login screen (greetd + Quickshell) on dark linen: type your account name and password; Sleep / Restart / Shut Down

## Install (Arch or CachyOS, any desktop)

```sh
git clone https://github.com/meakaandre-tech/lion
bash lion/install.sh --dry-run    # see what it would install and remove first (fine from fish too)
bash lion/install.sh
```

Best run from a TTY (Ctrl+Alt+F3) rather than inside the desktop it's about to remove. It asks for sudo, then:

1. installs Hyprland, greetd, kitty, Thunar, NetworkManager, PipeWire and Bluetooth
2. writes a base `~/.config/hypr/hyprland.lua` if you don't have one
3. installs MacShell, pinned to the version the patch was tested on, with auto-updates off so they can't undo the patch
4. applies the Lion patch, GTK theme, settings and NASA wallpapers
5. **removes the old desktops**: KDE Plasma and KDE apps, GNOME, Xfce, LXQt, Cinnamon, MATE, Budgie, Deepin, other window managers (Sway, i3, bspwm, …), their bars and notification daemons, other display managers (SDDM, Plasma Login Manager, GDM, LightDM, ly), CachyOS's desktop packages (`cachyos-kde-settings`, `cachyos-hyprland-settings`, Noctalia, …), plus anything only they used. It lists everything and asks you to type `yes` first. Network, audio, Bluetooth, graphics, firmware, kernels (incl. `linux-cachyos*`), the boot loader and snapshots (Limine, snapper), paru/yay, fish/zsh and CachyOS's system packages (`cachyos-settings`, keyring, mirrorlists, `chwd`) are protected. Old config folders are moved to `~/.local/share/lion-backup/<date>/`, not deleted
6. installs the Lion login screen and switches the login manager to greetd

Then reboot.

Options: `--dry-run` (change nothing), `--yes` (don't ask before removing), `--keep-old` (install everything but remove nothing and leave the login manager alone).

### Keys

| Keys | Action |
|---|---|
| Super + Space | Spotlight |
| Super + Return | Terminal (kitty) |
| Super + E | Files (Thunar) |
| Super + Q | Close window |
| Super + F / T | Maximise / float |
| Super + 1–9 | Workspaces |
| Super + L | Lock |
| Super + Z | MacShell settings |
| Super + Shift + E | Log out |

## Updating MacShell

Auto-updates are off. If you update by hand (`macshell-update`), run `python3 lion/lion-patch.py ~/.config/quickshell/MacShell` afterwards. It stops without changing anything if the new MacShell no longer matches.

## Turn off / undo

- Lion look off: set `"lionTheme": false` in `~/.config/macbar/settings.json`
- Undo the patch: restore the `*.prelion` backups in `~/.config/quickshell/MacShell` and `~/.config/gtk-*/`
- Login screen: `/etc/greetd/config.toml.prelion` holds the old greetd config; logs are in `/var/lib/lion-greeter/`. If the login screen ever fails, press Ctrl+Alt+F2 and log in on the text console
- Removed packages don't come back by themselves: reinstall them with pacman (e.g. `sudo pacman -S plasma-meta sddm`)

## Not included

- Icons: use an old Mac/Aqua icon pack
- Font: Lucida Grande isn't free; without it text falls back to Lucida Sans or Inter

## Files

| Path | What |
|---|---|
| `lion-patch.py` | Edits `MacBar.qml`, `MacDock.qml`, `WindowDecor.qml` |
| `MacShell/` | `LionLinen.qml` and the linen texture, copied next to the shell |
| `gtk/gtk.css` | GTK 3 / 4 styling |
| `greeter/` | The Lion login screen (`shell.qml`) and its greetd / Hyprland launch files |
| `install.sh` | Does all of the above |

## Credits

- MacShell is MIT-licensed © Rickky; this patch only changes a local install of it.
- N159: ESA/Webb, NASA & CSA, E. Sabbi, M. Zamani (ESA/Webb); Acknowledgement: M. H. Özsaraç — [nasa.gov/image-article/webb-sees-turbulent-star-nursery](https://www.nasa.gov/image-article/webb-sees-turbulent-star-nursery/)
- Other NASA images: [one](https://www.nasa.gov/wp-content/uploads/2026/12/55689088597-268d47a2b4-o.jpg), [two](https://www.nasa.gov/wp-content/uploads/2026/10/full-res-for-display.png). The NASA images are downloaded from nasa.gov by `install.sh`, not stored here.
