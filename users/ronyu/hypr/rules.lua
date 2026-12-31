hl.monitor {
    output = "eDP-1",
    mode = "1920x1080@165.01401",
    scale = 1.25
}
debug.disable_scale_checks = false;
hl.monitor {
    output = "DP-6",
    disabled = false,
    mode = "3440x1440@143.975006",
    bitdepth = 9,
    scale = 1.4,
    position = "0x0",
    vrr = false,
    reserved_area = 0
}
hl.monitor {
    output = "HDMI-A-2", 
    disabled = true,
}
hl.monitor {
    output = "DP-4", 
    disabled = true
}
for mon = 0, #hl.get_monitors(), 1 do
    for ws = 1, workspaces, 1 do
        hl.workspace_rule {
            workspace = tostring(mon*10 + ws),
            monitor = tostring(mon)
        }
    end
    hl.dispatch(
        hl.dsp.focus {
            monitor = tostring(mon)
        }
    )
    hl.dispatch(
        hl.dsp.focus {
            workspace = tostring(mon*10 + 1)
        }
    )
end
