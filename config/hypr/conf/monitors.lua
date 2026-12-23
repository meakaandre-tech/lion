-- Every screen at its preferred mode; Hyprland picks the scale (the Framework 16's 2560x1600 panel gets ~1.6).
-- To force one, e.g.:  hl.monitor({ output = "eDP-1", mode = "2560x1600@165", position = "0x0", scale = 1.6 })
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})
