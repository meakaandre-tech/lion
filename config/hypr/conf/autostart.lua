-- Noctalia is the whole desktop shell: bar, launcher, Control Center, notifications, popups, lock screen,
-- idle, wallpaper and password prompts. The foot server makes new terminals open instantly.
hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia")
    hl.exec_cmd("foot --server")
end)
