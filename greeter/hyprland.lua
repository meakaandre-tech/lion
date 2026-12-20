-- The tiny Hyprland that only hosts the Lion login screen (Hyprland 0.55+ Lua config).
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        touchpad = { natural_scroll = true, tap_to_click = true },
    },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = 0x2b2d31,
        disable_autoreload       = true,
        disable_watchdog_warning = true,
    },
    animations = { enabled = false },
})

-- run.sh starts the login screen and ends this Hyprland when it quits
hl.on("hyprland.start", function()
    hl.exec_cmd("/usr/local/share/lion-greeter/run.sh")
end)
