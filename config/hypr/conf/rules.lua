-- ignore apps asking to maximise themselves
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- fix XWayland drag-and-drop ghosts
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- small utility windows float
hl.window_rule({
    name  = "float-utilities",
    match = { class = "^(org.pulseaudio.pavucontrol|pavucontrol|blueman-manager|nm-connection-editor|org.gnome.FileRoller|xdg-desktop-portal-gtk)$" },
    float = true,
})
hl.window_rule({
    name  = "float-dialogs",
    match = { title = "^(Open File|Save File|Save As|Open Folder|File Operation Progress|Confirm to replace files)(.*)$" },
    float = true,
})

-- Noctalia (from its Hyprland guide): it animates its own surfaces, so no Hyprland layer animations; blur behind them
hl.layer_rule({
    name  = "noctalia-no-anim",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    no_anim = true,
})
hl.layer_rule({
    name  = "noctalia-blur",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    ignore_alpha = 0.5,
    blur = true,
    blur_popups = true,
})
-- Noctalia's Settings window (Super + ,) floats
hl.window_rule({
    name  = "float-noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = "monitor_w*0.5625 monitor_h*0.85",
})
