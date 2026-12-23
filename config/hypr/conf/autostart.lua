-- Kept small on purpose (RAM for games): no tray applets. Wi-Fi, Bluetooth and sound live in the bar's menus.
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start hyprpolkitagent")              -- password prompts for admin actions
    hl.exec_cmd("qs -c macbar")                                        -- the macOS-style menu bar
    hl.exec_cmd("mako")
    hl.exec_cmd("foot --server")                                       -- footclient opens instantly
    hl.exec_cmd("hypridle")
    hl.exec_cmd("sh ~/.config/hypr/scripts/wallpaper.sh")
end)
