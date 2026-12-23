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

-- blur behind the see-through menu bar and its dropdowns, like macOS
-- (ignore_alpha: only the visible parts are blurred, not the invisible click-catcher behind an open menu)
hl.layer_rule({
    name  = "blur-macbar",
    match = { namespace = "^(macbar|macbar-menu|macbar-osd)$" },
    blur  = true,
    ignore_alpha = 0.2,
})
