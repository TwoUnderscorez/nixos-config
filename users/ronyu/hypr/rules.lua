-- Allow any scale
hl.config({
    debug = {
        disable_scale_checks = true,
    },
})

-- Monitors (mode, scale, position) are set in DMS's display settings, which
-- saves them per monitor model + serial to ~/.config/hypr/dms/outputs.lua
-- (loaded at the end of hyprland.lua). Until then, every monitor gets its
-- preferred mode and is placed automatically.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- Ignore apps asking to be maximized (fixes kitty)
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Workspaces are put on monitors by binds.lua (show_workspace), so no
-- workspace rules: they'd have to name monitors before they exist.
