require("math")

-- Variables
terminal = "kitty"
mainMod = "SUPER"
zoom_factor = 0.25
zoom_pan_step = 20

-- Functions

--[[
    Windows-style workspaces: workspace n (1..workspaces) spans all monitors.
    Monitor k, counted from 0 left to right among the *enabled* monitors,
    shows Hyprland workspace k*10 + n, so each monitor keeps its own windows
    per workspace. (Not monitor IDs: disabled monitors take IDs too.)
]]

-- Enabled monitors, left to right (top to bottom when level).
local function monitors_in_order()
    local mons = hl.get_monitors()
    table.sort(mons, function(a, b)
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)
    return mons
end

-- The Hyprland workspace monitor k (1-based, as from ipairs) shows for n.
local function workspace_on(k, n)
    return tostring((k - 1) * 10 + n)
end

-- The workspace number (1..workspaces) on screen, read from the focused monitor.
local function current_workspace()
    local mon = hl.get_active_monitor()
    local ws = mon and mon.active_workspace
    local n = ws and ws.id and ws.id % 10 or 0
    if n < 1 or n > workspaces then return 1 end
    return n
end

-- The focused monitor: its place k in monitors_in_order(), and the monitor.
local function focused_monitor()
    local focused = hl.get_active_monitor()
    for k, mon in ipairs(monitors_in_order()) do
        if focused and mon.name == focused.name then return k, mon end
    end
end

-- Show workspace n on every monitor; keyboard focus stays where it is.
function show_workspace(n)
    for k, mon in ipairs(monitors_in_order()) do
        mon:set_workspace(workspace_on(k, n))
    end
end

--[[
    Switch all monitors by direction, 'n' for next and 'p' for previous, or
    to a number. With move_window, take the focused window along (it stays on
    its monitor); add follow = false to only send the window and stay put.
    With this_monitor, switch only the focused monitor.
]]
function focus_workspace(kwargs)
    local direction = kwargs.direction
    local number = kwargs.number
    local move_window = kwargs.move_window or false
    local follow = kwargs.follow ~= false
    local this_monitor = kwargs.this_monitor or false
    if direction ~= "n" and direction ~= "p" and type(number) ~= "number" then
        error("focus_workspace: give a number, or direction 'n' or 'p'")
    end
    return function()
        local n = number
        if direction == "n" then
            n = current_workspace() % workspaces + 1
        elseif direction == "p" then
            n = (current_workspace() - 2) % workspaces + 1
        end
        local k, mon = focused_monitor()
        if move_window and k then
            hl.dispatch(hl.dsp.window.move { workspace = workspace_on(k, n), follow = follow })
        end
        if not follow then return end
        if this_monitor then
            if mon then mon:set_workspace(workspace_on(k, n)) end
        else
            show_workspace(n)
        end
    end
end

-- When zoomed, WASD pans the magnifier by moving the cursor; otherwise it
-- performs the normal scroller consume/expel action.
local function zoom_or_layout(dx, dy, layout_msg)
    if hl.get_config("cursor.zoom_factor") > 1 then
        local pos = hl.get_cursor_pos()
        if pos then
            hl.dispatch(hl.dsp.cursor.move({x = pos.x + dx, y = pos.y + dy}))
        end
    else
        hl.dispatch(hl.dsp.layout(layout_msg))
    end
end

-- Start every monitor on workspace 1 (fires on the first frame, when the
-- monitors exist), and give a monitor plugged in later the workspace the
-- others show.
hl.on("hyprland.start", function() show_workspace(1) end)
hl.on("monitor.added", function() show_workspace(current_workspace()) end)

-- Keyboard layouts
hl.config({
  input = {
    kb_layout = "us,il",
    kb_options = "grp:alt_shift_toggle",
  },
})

-- General
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.kill())
hl.bind(mainMod .. " + CTRL + SHIFT + Q", hl.dsp.exit())
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.reload_config()) -- like mango
hl.bind(mainMod .. " + BackSpace", hl.dsp.exec_cmd("kitten quick-access-terminal"))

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
---- Switch only the focused monitor's workspace by number
for ws = 1, workspaces, 1 do
    hl.bind(mainMod .. " + CTRL + " .. tostring(math.fmod(ws, 10)), focus_workspace {
        number = ws,
        this_monitor = true
    })
end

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
--- To the previous/next workspace, without following it
hl.bind(mainMod .. " + ALT + Prior", focus_workspace {direction = "p", move_window = true, follow = false})
hl.bind(mainMod .. " + ALT + Next", focus_workspace {direction = "n", move_window = true, follow = false})
hl.bind(mainMod .. " + CTRL + ALT + Comma", focus_workspace {direction = "p", move_window = true, follow = false})
hl.bind(mainMod .. " + CTRL + ALT + Period", focus_workspace {direction = "n", move_window = true, follow = false})
--- To monitor (like mango's tagmon): the window lands on that monitor's
--- part of the current workspace, and focus goes with it
hl.bind(mainMod .. " + CTRL + SHIFT + Right", hl.dsp.window.move {monitor = "r"})
hl.bind(mainMod .. " + CTRL + SHIFT + Left", hl.dsp.window.move {monitor = "l"})
hl.bind(mainMod .. " + CTRL + SHIFT + Up", hl.dsp.window.move {monitor = "u"})
hl.bind(mainMod .. " + CTRL + SHIFT + Down", hl.dsp.window.move {monitor = "d"})
hl.bind(mainMod .. " + CTRL + SHIFT + L", hl.dsp.window.move {monitor = "r"})
hl.bind(mainMod .. " + CTRL + SHIFT + H", hl.dsp.window.move {monitor = "l"})
hl.bind(mainMod .. " + CTRL + SHIFT + K", hl.dsp.window.move {monitor = "u"})
hl.bind(mainMod .. " + CTRL + SHIFT + J", hl.dsp.window.move {monitor = "d"})
--- Scroller consume/expel column
hl.bind(mainMod .. " + w", function ()
    zoom_or_layout(0, -zoom_pan_step, "consume_or_expel prev")
end)
hl.bind(mainMod .. " + a", function ()
    zoom_or_layout(-zoom_pan_step, 0, "consume_or_expel prev")
end)
hl.bind(mainMod .. " + s", function ()
    zoom_or_layout(0, zoom_pan_step, "consume_or_expel next")
end)
hl.bind(mainMod .. " + d", function ()
    zoom_or_layout(zoom_pan_step, 0, "consume_or_expel next")
end)
-- Controlling windows
--- Resize
hl.bind(mainMod .. " + X", hl.dsp.layout("colresize +conf"))
hl.bind(mainMod .. " + Z", hl.dsp.layout("colresize -conf"))
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
---- Resize mode: arrow keys resize the window until Escape
hl.bind(mainMod .. " + R", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    local opts = { repeating = true }
    hl.bind("Up", hl.dsp.window.resize {x = 0, y = -20, relative = true}, opts)
    hl.bind("Down", hl.dsp.window.resize {x = 0, y = 20, relative = true}, opts)
    hl.bind("Left", hl.dsp.window.resize {x = -20, y = 0, relative = true}, opts)
    hl.bind("Right", hl.dsp.window.resize {x = 20, y = 0, relative = true}, opts)
    hl.bind("Escape", hl.dsp.submap("reset"))
end)
--- Maximize / fullscreen
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen {mode = "maximized"})
hl.bind(mainMod .. " + mouse:274", function () -- mouse middle button (wheel click)
    if hl.get_config("cursor.zoom_factor") > 1 then
        hl.config { cursor = {zoom_factor = 1} }
    else
        hl.dispatch(hl.dsp.window.fullscreen {mode = "maximized"})
    end
end)

hl.bind(mainMod .. " + CTRL + SHIFT + F", hl.dsp.window.fullscreen {mode = "fullscreen"})
---- Fake fullscreen: the app thinks it's fullscreen, the window stays put
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen_state {internal = 0, client = 2, action = "toggle"})
--- Toggle floating
hl.bind(mainMod .. " + Escape", hl.dsp.window.float {action = "toggle"})
--- Drag windows
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })


-- vicinae
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd("vicinae open"))
hl.bind(mainMod .. " + ALT + Space", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/system/run"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/clipboard/history"))
hl.bind(mainMod .. " + Period", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/core/search-emojis"))
hl.bind(mainMod .. " + grave", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/wm/switch-windows"))

-- Window overview (hyprwinview plugin): windows on the workspace each monitor
-- shows. Type to filter, arrows to move, Enter to go, Escape to close.
hl.bind(mainMod .. " + Tab", function()
    hl.plugin.hyprwinview.overview("toggle visible-workspaces")
end)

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
-- Pane with mod+w/a/s/d when zoomed in
-- Set it to 0 so every scroll tick is consumed by the bind instead of scrolling
-- the app under the cursor.
hl.config { binds = { scroll_event_delay = 0 } }
-- Keep the zoom camera attached to the cursor.
hl.config { cursor = { zoom_detached_camera = false } }
hl.bind(mainMod .. " + 0", function ()
    -- or mod + mouse_middle_button, see above
    hl.config { cursor = {zoom_factor = 1} }
end)
hl.bind(mainMod .. " + equal", function ()
    hl.config { cursor = {zoom_factor = hl.get_config("cursor.zoom_factor") + zoom_factor} }
end)
hl.bind(mainMod .. " + minus", function ()
    hl.config { cursor = {zoom_factor = math.max(1, hl.get_config("cursor.zoom_factor") - zoom_factor)} }
end)
hl.bind(mainMod .. " + mouse_up", function ()
    hl.config { cursor = {zoom_factor = hl.get_config("cursor.zoom_factor") + zoom_factor} }
end)
hl.bind(mainMod .. " + mouse_down", function ()
    hl.config { cursor = {zoom_factor = math.max(1, hl.get_config("cursor.zoom_factor") - zoom_factor)} }
end)
