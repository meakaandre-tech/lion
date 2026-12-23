-- Kept small on purpose (RAM for games): no tray applets. Wi-Fi and Bluetooth open from the bar when clicked.
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start hyprpolkitagent")              -- password prompts for admin actions
    hl.exec_cmd("waybar")
    hl.exec_cmd("mako")
    hl.exec_cmd("foot --server")                                       -- footclient opens instantly
    hl.exec_cmd("hypridle")
    hl.exec_cmd("sh ~/.config/hypr/scripts/wallpaper.sh")
end)
