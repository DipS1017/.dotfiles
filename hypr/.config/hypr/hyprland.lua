-- Hyprland config (Lua, needed since hyprland.conf is no longer read).
-- Ported from hyprland.conf + conf/*.conf, with noctalia 5 commands, input,
-- monitors and Jarvis binds taken from the niri config.
-- Wiki: https://wiki.hypr.land/configuring/
-- Check edits with: Hyprland --verify-config

local terminal    = "kitty"
local fileManager = "thunar"
local browser     = "firefox"

local function noctalia(cmd)
    return hl.dsp.exec_cmd("noctalia msg " .. cmd)
end

------------------
---- MONITORS ----
------------------
-- Same layout as niri: laptop on the left, HDMI on the right.

hl.monitor({ output = "eDP-1",    mode = "2560x1600@60",  position = "0x80",   scale = 1.6 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@180", position = "1600x0", scale = 1 })
hl.monitor({ output = "",         mode = "preferred",     position = "auto",   scale = "auto" })

---------------------
---- ENVIRONMENT ----
---------------------

hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("TERMINAL", terminal)
hl.env("XCURSOR_THEME", "default")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "default")
hl.env("HYPRCURSOR_SIZE", "24")

-------------------
---- AUTOSTART ----
-------------------
-- Slack lands in its special workspace via the window rules below. Discord and
-- Spotify do too, but only when opened by hand.

hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia --daemon")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("slack")
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------

local primary = "rgb(d0bcff)"
local outline = "rgb(948f99)"
local err     = "rgb(f2b8b5)"

hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 4,
        border_size = 2,
        layout      = "scrolling",
        col = {
            active_border   = primary,
            inactive_border = outline,
        },
    },

    decoration = {
        rounding         = 12,
        active_opacity   = 1.0,
        inactive_opacity = 1.0, -- niri used 0.9
        shadow = {
            enabled      = true,
            range        = 30,
            render_power = 4,
            offset       = "0 5",
            color        = "rgba(00000070)",
        },
    },

    group = {
        col = {
            border_active          = primary,
            border_inactive        = outline,
            border_locked_active   = err,
            border_locked_inactive = outline,
        },
        groupbar = {
            col = {
                active          = primary,
                inactive        = outline,
                locked_active   = err,
                locked_inactive = outline,
            },
        },
    },

    -- Like niri: every window is a full-width column in a strip that slides on the
    -- x axis, so windows never overlap or split the screen.
    scrolling = {
        direction              = "right",
        column_width           = 1.0,
        explicit_column_widths = "0.5, 1.0", -- SUPER + F switches between these
        wrap_focus             = false,
        wrap_swapcol           = false,
    },

    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        vrr                      = 0,
    },

    animations = { enabled = true },
})

for _, leaf in ipairs({ "windowsIn", "windowsOut", "workspaces", "border" }) do
    hl.animation({ leaf = leaf, enabled = true, speed = 1, bezier = "default" })
end
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "default" }) -- the strip sliding
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "default" })

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout          = "us",
        kb_options         = "caps:ctrl_modifier",
        numlock_by_default = true,
        repeat_delay       = 175,
        repeat_rate        = 35,
        sensitivity        = 0,
        accel_profile      = "flat",
        follow_mouse       = 1,
        focus_on_close     = 1,
        touchpad = {
            natural_scroll = true,
            tap_to_click   = true,
        },
    },

    binds = {
        scroll_event_delay               = 0,
        hide_special_on_workspace_change = true, -- don't leave Slack etc. covering it
    },
})

hl.device({ name = "gxt7863:00-27c6:01e0-touchpad", accel_profile = "adaptive" })

----------------------
---- WINDOW RULES ----
----------------------

-- Apps can't maximize themselves: that would lift them out of the strip
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

local function float(class, title)
    hl.window_rule({ match = { class = class, title = title }, float = true })
end

float("^(gnome-calculator|org\\.gnome\\.Calculator|galculator)$")
float("^(blueman-manager)$")
float("^(org\\.gnome\\.Nautilus)$")
float("^(xdg-desktop-portal.*)$")
float("^(zoom)$")
float("^(firefox)$", "^(Picture-in-Picture)$")

hl.window_rule({ match = { class = "^(steam)$", title = "^(notificationtoasts.*)$" }, pin = true })

hl.window_rule({ match = { class = "(?i)^slack$" },   workspace = "special:slack silent" })
hl.window_rule({ match = { class = "(?i)^discord$" }, workspace = "special:discord silent" })
hl.window_rule({ match = { class = "(?i)^spotify$" }, workspace = "special:spotify silent" })

-- Keep each special workspace to its own app: anything else opened while it is showing
-- (a link clicked in Slack, say) goes to the normal workspace. Dialogs stay.
hl.on("window.open", function(w)
    local ws = w and w.workspace
    if not (ws and ws.special) or w.floating or w.class == "" then return end
    local app, normal = ws.name:gsub("^special:", ""), hl.get_active_workspace()
    if normal and not w.class:lower():find(app, 1, true) then
        hl.dispatch(hl.dsp.window.move({ window = w, workspace = normal.id }))
    end
end)

-- Fix some dragging issues with XWayland (from the default config)
hl.window_rule({
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

---------------------
---- KEYBINDINGS ----
---------------------

local function bind(keys, action, opts)
    return hl.bind(keys, action, opts)
end

-- Apps
bind("SUPER + Return", hl.dsp.exec_cmd(terminal))
bind("SUPER + E",      hl.dsp.exec_cmd(fileManager))
bind("SUPER + B",      hl.dsp.exec_cmd(browser))

-- Noctalia
bind("SUPER + Space",   noctalia("panel-toggle launcher"))
bind("SUPER + V",       noctalia("panel-toggle clipboard"))
bind("SUPER + N",       noctalia("panel-toggle control-center notifications"))
bind("SUPER + Y",       noctalia("panel-toggle wallpaper"))
bind("SUPER + X",       noctalia("panel-toggle session"))
bind("SUPER + comma",   noctalia("settings-toggle"))
bind("SUPER + Tab",     noctalia("window-switcher"))
bind("SUPER + ALT + L", noctalia("session lock"))
bind("SUPER + SHIFT + E", hl.dsp.exit())

-- Jarvis voice assistant
bind("SUPER + A",         hl.dsp.exec_cmd("$HOME/.local/bin/jarvisctl listen"))
bind("SUPER + SHIFT + A", hl.dsp.exec_cmd("$HOME/.local/bin/jarvis-menu"))

-- Volume, media, brightness
local held   = { locked = true, repeating = true }
local locked = { locked = true }
bind("XF86AudioRaiseVolume",  noctalia("volume-up"),       held)
bind("XF86AudioLowerVolume",  noctalia("volume-down"),     held)
bind("XF86AudioMute",         noctalia("volume-mute"),     locked)
bind("XF86AudioMicMute",      noctalia("mic-mute"),        locked)
bind("XF86AudioPlay",         noctalia("media toggle"),    locked)
bind("XF86AudioPause",        noctalia("media toggle"),    locked)
bind("XF86AudioStop",         noctalia("media stop"),      locked)
bind("XF86AudioPrev",         noctalia("media previous"),  locked)
bind("XF86AudioNext",         noctalia("media next"),      locked)
bind("XF86MonBrightnessUp",   noctalia("brightness-up"),   held)
bind("XF86MonBrightnessDown", noctalia("brightness-down"), held)

-- Windows
bind("SUPER + Q",             hl.dsp.window.close())
bind("SUPER + F",             hl.dsp.layout("colresize +conf")) -- half / full width
bind("SUPER + SHIFT + F",     hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
bind("SUPER + SHIFT + T",     hl.dsp.window.float({ action = "toggle" }))
bind("SUPER + W",             hl.dsp.group.toggle())

-- Move the window along the strip. No event fires for that, so refresh the bar dots here.
local function swap(side)
    return function()
        hl.dispatch(hl.dsp.layout("swapcol " .. side))
        push_dots()
    end
end

-- Directions: SUPER focus, +SHIFT move window, +CTRL focus monitor, +SHIFT+CTRL move to monitor.
-- Left/right slide along the strip.
local directions = {
    left = "left", down = "down", up = "up", right = "right",
    H = "left", J = "down", K = "up", L = "right",
}
for key, dir in pairs(directions) do
    local side = dir:sub(1, 1)
    local move = hl.dsp.window.move({ direction = dir })
    if side == "l" or side == "r" then move = swap(side) end
    bind("SUPER + " .. key,                hl.dsp.focus({ direction = dir }))
    bind("SUPER + SHIFT + " .. key,        move)
    bind("SUPER + CTRL + " .. key,         hl.dsp.focus({ monitor = side }))
    bind("SUPER + SHIFT + CTRL + " .. key, hl.dsp.window.move({ monitor = side }))
end
for key, side in pairs({ Page_Down = "r", U = "r", mouse_down = "r", Page_Up = "l", I = "l", mouse_up = "l" }) do
    bind("SUPER + " .. key,        hl.dsp.layout("focus " .. side))
    bind("SUPER + CTRL + " .. key, swap(side))
end

-- Three-finger swipe: slides the strip, or closes the special workspace (Slack,
-- Discord, Spotify) if one is open.
local function close_special()
    local ws = hl.get_active_special_workspace()
    if ws then hl.dispatch(hl.dsp.workspace.toggle_special((ws.name:gsub("^special:", "")))) end
end

local last_special = "special:slack" -- the one opened most recently
local swipe_closes = false
local function set_swipe(closes)
    hl.gesture({ fingers = 3, direction = "horizontal", action = closes and close_special or "scroll_move" })
    swipe_closes = closes
end
set_swipe(false)

local function update_swipe() -- delayed, so a swipe is never replaced while it is running
    hl.timer(function()
        local special = hl.get_active_special_workspace()
        if special then last_special = special.name end
        local closes = special ~= nil
        if closes == swipe_closes then return end
        hl.gesture({ fingers = 3, direction = "horizontal", action = "unset" })
        set_swipe(closes)
    end, { timeout = 20, type = "oneshot" })
end
hl.on("workspace.special_active", update_swipe)
hl.on("config.reloaded", update_swipe)

-- Three fingers down: bring back the last special workspace, or close the open one.
-- If its app has been closed since, use another one that has a window.
local function toggle_last_special()
    if hl.get_active_special_workspace() then return close_special() end
    local target
    for _, ws in ipairs(hl.get_workspaces()) do
        if ws.special and ws.windows > 0 and (not target or ws.name == last_special) then target = ws.name end
    end
    if target then hl.dispatch(hl.dsp.workspace.toggle_special((target:gsub("^special:", "")))) end
end
hl.gesture({ fingers = 3, direction = "down", action = toggle_last_special })

-- Resize
local rep = { repeating = true }
bind("SUPER + minus",         hl.dsp.window.resize({ x = -100, y = 0, relative = true }), rep)
bind("SUPER + equal",         hl.dsp.window.resize({ x = 100,  y = 0, relative = true }), rep)
bind("SUPER + SHIFT + minus", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), rep)
bind("SUPER + SHIFT + equal", hl.dsp.window.resize({ x = 0, y = 100,  relative = true }), rep)
bind("SUPER + mouse:272",     hl.dsp.window.drag(),   { mouse = true })
bind("SUPER + mouse:273",     hl.dsp.window.resize(), { mouse = true })

-- Workspaces: each one is its own strip of windows
local workspaces = { "Personal", "Work" } -- SUPER + 1, SUPER + 2, ...
local function go(i, move_window)
    if move_window then
        hl.dispatch(hl.dsp.window.move({ workspace = i }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = i }))
    end
    hl.exec_cmd(("noctalia msg osd-show stack-2 '%s'"):format(workspaces[i]))
end
for i = 1, #workspaces do
    bind("SUPER + " .. i,         function() go(i) end)
    bind("SUPER + SHIFT + " .. i, function() go(i, true) end)
end

-- Four-finger swipe: left for the next workspace, right for the previous one
local function swipe_workspace(by)
    local ws = hl.get_active_workspace()
    local target = ws and ws.id and ws.id + by
    if target and workspaces[target] then go(target) end
end
hl.gesture({ fingers = 4, direction = "left",  action = function() swipe_workspace(1) end })
hl.gesture({ fingers = 4, direction = "right", action = function() swipe_workspace(-1) end })

-- Bar dots: tell the noctalia plugin (dips/workspace-dots) which windows are in the
-- current strip, one dot per column. An empty workspace still gets one dot.
-- Global, because the plugin calls it through hyprctl when it starts.
local last_focused = {} -- workspace id -> strip window focused last (floating ones have no dot)
function push_dots()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local function column(w)
        local l = w and w.layout
        return l and l.column and l.column.index
    end
    local focused = hl.get_active_window()
    if not (focused and focused.workspace and focused.workspace.id == ws.id and column(focused)) then
        focused = nil
    end
    local current = focused and column(focused)
    if focused then last_focused[ws.id] = focused.address end
    local first, order = {}, {}
    for _, w in ipairs(hl.get_workspace_windows(ws)) do
        local c = column(w)
        if c and not current and w.address == last_focused[ws.id] then current = c end
        if c and not first[c] then
            first[c] = w.address
            order[#order + 1] = c
        end
    end
    table.sort(order)
    local ids = {}
    for i, c in ipairs(order) do ids[i] = first[c] end
    if #ids == 0 then ids[1] = "none" end
    hl.exec_cmd(("noctalia msg plugin dips/workspace-dots:dots all windows '%s|%s'")
        :format(first[current or order[1]] or ids[1], table.concat(ids, ",")))
end

local dots_pending = false
local function queue_dots() -- wait for the event to settle, and merge bursts
    if dots_pending then return end
    dots_pending = true
    hl.timer(function()
        dots_pending = false
        push_dots()
    end, { timeout = 30, type = "oneshot" })
end
for _, event in ipairs({ "workspace.active", "window.active", "window.open", "window.destroy",
                         "window.move_to_workspace", "window.update_state" }) do
    hl.on(event, queue_dots)
end

-- Special workspaces
for key, name in pairs({ D = "discord", C = "slack", S = "spotify" }) do
    bind("SUPER + " .. key,         hl.dsp.workspace.toggle_special(name))
    bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = "special:" .. name }))
end

-- Screenshots and recording
bind("SUPER + R",         hl.dsp.exec_cmd("hyprshot -m region"))
bind("Print",             hl.dsp.exec_cmd("hyprshot -m region"))
bind("CTRL + Print",      hl.dsp.exec_cmd("hyprshot -m output"))
bind("ALT + Print",       hl.dsp.exec_cmd("hyprshot -m window"))
bind("SUPER + SHIFT + R", hl.dsp.exec_cmd("~/.config/hypr/scripts/screen_record.sh"))
