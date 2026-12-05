require("math")

-- Variables
terminal = "kitty"
mainMod = "SUPER"
zoom_factor = 0.25

-- Functions

--[[
    Focus by direction, 'n' for next and 'p' for previous.
    Or by number, set number to a number
    Set move_window to true also move the focused window to the workspace.
]]
function focus_workspace(kwargs)
    local direction = kwargs.direction or nil
    local number = kwargs.number or nil
    local move_window = kwargs.move_window or false
    if direction == "n" then
        direction = "r+1"
    elseif direction == "p" then
        direction = "r-1"
    elseif type(number) ~= "number" then
        error("ws must be a number or direction")
    end
    return function ()
        local cur_mon, monitors = hl.get_active_monitor().id, hl.get_monitors()
        if move_window then
            hl.dispatch(
                hl.dsp.window.move {
                    workspace = direction or tostring(cur_mon*10 + number)
                }
            )
        end
        for i = 0, #monitors-1, 1 do
            local mon = math.fmod(cur_mon + i + 1, #monitors)
            local ws = direction or tostring(mon*10 + number)
            hl.dispatch(
                hl.dsp.focus {
                    monitor = mon
                }
            )
            hl.dispatch(
                hl.dsp.focus {
                    workspace = ws
                }
            )
        end
    end
end

-- General
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.kill())
hl.bind(mainMod .. " + CTRL + SHIFT + Q", hl.dsp.exit())

-- Moving Focus
--- Windows
hl.bind(mainMod .. " + Right", hl.dsp.layout("focus right"))
hl.bind(mainMod .. " + Left", hl.dsp.layout("focus left"))
hl.bind(mainMod .. " + Up", hl.dsp.layout("focus up"))
hl.bind(mainMod .. " + Down", hl.dsp.layout("focus down"))
hl.bind(mainMod .. " + L", hl.dsp.layout("focus right"))
hl.bind(mainMod .. " + H", hl.dsp.layout("focus left"))
hl.bind(mainMod .. " + K", hl.dsp.layout("focus up"))
hl.bind(mainMod .. " + J", hl.dsp.layout("focus down"))
hl.bind("ALT + TAB", hl.dsp.focus { last = 1} )
--- Monitors
hl.bind(mainMod .. " + CTRL + Right", hl.dsp.focus {direction = "r"})
hl.bind(mainMod .. " + CTRL + Left", hl.dsp.focus {direction = "l"})
hl.bind(mainMod .. " + CTRL + Up", hl.dsp.focus {direction = "u"})
hl.bind(mainMod .. " + CTRL + Down", hl.dsp.focus {direction = "d"})
hl.bind(mainMod .. " + CTRL + L", hl.dsp.focus {direction = "r"})
hl.bind(mainMod .. " + CTRL + H", hl.dsp.focus {direction = "l"})
hl.bind(mainMod .. " + CTRL + K", hl.dsp.focus {direction = "u"})
hl.bind(mainMod .. " + CTRL + J", hl.dsp.focus {direction = "d"})
--- Workspaces
---- Switch to workspace on all monitors by number
for ws = 1, workspaces, 1 do
    hl.bind(mainMod .. " + " .. tostring(math.fmod(ws, 10)), focus_workspace {number = ws})
end
---- Switch to workspace on all monitors by direction
hl.bind(mainMod .. " + Next", focus_workspace {direction = "n"})
hl.bind(mainMod .. " + Prior", focus_workspace {direction = "p"})
hl.bind(mainMod .. " + CTRL + Period", focus_workspace {direction = "n"})
hl.bind(mainMod .. " + CTRL + Comma", focus_workspace {direction = "p"})

-- Moving Windows
--- Swapping them
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.window.swap {direction = "right"})
hl.bind(mainMod .. " + SHIFT + Left", hl.dsp.window.swap {direction = "left"})
hl.bind(mainMod .. " + SHIFT + Up", hl.dsp.window.swap {direction = "up"})
hl.bind(mainMod .. " + SHIFT + Down", hl.dsp.window.swap {direction = "down"})
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.swap {direction = "right"})
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.swap {direction = "left"})
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.swap {direction = "up"})
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.swap {direction = "down"})
--- Swapping them (scroller column)
--- TODO: Make a function and get layout
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.layout("swapcol r"))
hl.bind(mainMod .. " + SHIFT + A", hl.dsp.layout("swapcol l"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.layout("swapcol l"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.layout("swapcol r"))
--- To workspace
for ws = 1, workspaces, 1 do
    hl.bind(mainMod .. " + SHIFT + " .. tostring(math.fmod(ws, 10)), focus_workspace {
        number = ws, 
        move_window = true
    })
end
--- To monitor
--- Scroller consume/expel column
hl.bind(mainMod .. " + w", hl.dsp.layout("consume_or_expel prev"))
hl.bind(mainMod .. " + a", hl.dsp.layout("consume_or_expel prev"))
hl.bind(mainMod .. " + s", hl.dsp.layout("consume_or_expel next"))
hl.bind(mainMod .. " + d", hl.dsp.layout("consume_or_expel next"))
-- Controlling windows
--- Resize
hl.bind(mainMod .. " + X", hl.dsp.layout("colresize +conf"))
hl.bind(mainMod .. " + Z", hl.dsp.layout("colresize -conf"))
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
--- Toggle floating
hl.bind(mainMod .. " + Escape", hl.dsp.window.float {action = "toggle"})
--- Drag windows
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })


-- vicinae
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd("vicinae open"))
hl.bind(mainMod .. " + ALT + Space", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/system/run"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/clipboard/history"))
hl.bind(mainMod .. " + Period", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/core/search-emojis"))
hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/wm/switch-windows"))

-- DMS
hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd("dms ipc lock lock"))
hl.bind(mainMod .. " + Pause", hl.dsp.exec_cmd("dms ipc settings open"))
hl.bind(mainMod .. " + n", hl.dsp.exec_cmd("dms ipc notepad toggle"))
hl.bind(mainMod .. " + SHIFT + n", hl.dsp.exec_cmd("dms ipc notepad toggleExpand"))
hl.bind(mainMod .. " + ALT + n", hl.dsp.exec_cmd("dms ipc notepad toggleExpand"))
hl.bind(mainMod .. " + CTRL + n", hl.dsp.exec_cmd("dms ipc notepad toggleExpand"))

-- Media controls
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("dms ipc mpris playPause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("dms ipc mpris next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("dms ipc mpris previous"))
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("dms ipc mpris stop"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("dms ipc audio increment 3"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("dms ipc audio decrement 3"))
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("dms ipc audio mute"))

-- Screenshot
hl.bind("Print", hl.dsp.exec_cmd("slurp | grim -g - - | swappy -f -"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd("grim - | swappy -f -"))

-- Zoom
hl.bind(mainMod .. " + 0", function ()
    hl.config { cursor = {zoom_factor = 1} }
end)
hl.bind(mainMod .. " + equal", function ()
    hl.config { cursor = {zoom_factor = hl.get_config("cursor.zoom_factor") + zoom_factor} }
end)
hl.bind(mainMod .. " + minus", function ()
    hl.config { cursor = {zoom_factor = math.max(1, hl.get_config("cursor.zoom_factor") - zoom_factor)} }
end)
