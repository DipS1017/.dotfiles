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
-- The chat/music apps land in their special workspaces via the window rules below.

hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia --daemon")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("slack")
    hl.exec_cmd("discord")
    hl.exec_cmd("spotify")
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
        layout      = "dwindle",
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

    dwindle = { preserve_split = true },
    master  = { mfact = 0.5 },

    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        vrr                      = 0,
        -- Keep windows maximized when switching to them or closing the one on top
        on_focus_under_fullscreen      = 1,
        exit_window_retains_fullscreen = true,
    },

    animations = { enabled = true },
})

for _, leaf in ipairs({ "windowsIn", "windowsOut", "windowsMove", "workspaces", "border" }) do
    hl.animation({ leaf = leaf, enabled = true, speed = 1, bezier = "default" })
end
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
        scroll_event_delay          = 0,
        movefocus_cycles_fullscreen = true, -- SUPER + H/L steps through maximized windows
    },

    gestures = {
        workspace_swipe_distance                 = 700,
        workspace_swipe_cancel_ratio             = 0.15,
        workspace_swipe_min_speed_to_force       = 5,
        workspace_swipe_direction_lock           = true,
        workspace_swipe_direction_lock_threshold = 10,
        workspace_swipe_create_new               = true,
    },
})

hl.device({ name = "gxt7863:00-27c6:01e0-touchpad", accel_profile = "adaptive" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

----------------------
---- WINDOW RULES ----
----------------------

-- Open every new tiled window maximized, like niri did (SUPER + F to un-maximize).
-- Apps' own maximize requests are ignored: they would toggle it straight back off.
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })
hl.on("window.open", function(w)
    if w and not w.floating then
        hl.dispatch(hl.dsp.window.fullscreen({ window = w, mode = "maximized", action = "set" }))
    end
end)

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
bind("SUPER + F",             hl.dsp.window.fullscreen({ mode = "maximized" }))
bind("SUPER + SHIFT + F",     hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
bind("SUPER + SHIFT + T",     hl.dsp.window.float({ action = "toggle" }))
bind("SUPER + W",             hl.dsp.group.toggle())
bind("SUPER + bracketleft",   hl.dsp.layout("preselect l"))
bind("SUPER + bracketright",  hl.dsp.layout("preselect r"))

-- Directions: SUPER focus, +SHIFT move window, +CTRL focus monitor, +SHIFT+CTRL move to monitor
local directions = {
    left = "left", down = "down", up = "up", right = "right",
    H = "left", J = "down", K = "up", L = "right",
}
for key, dir in pairs(directions) do
    local mon = dir:sub(1, 1)
    bind("SUPER + " .. key,                hl.dsp.focus({ direction = dir }))
    bind("SUPER + SHIFT + " .. key,        hl.dsp.window.move({ direction = dir }))
    bind("SUPER + CTRL + " .. key,         hl.dsp.focus({ monitor = mon }))
    bind("SUPER + SHIFT + CTRL + " .. key, hl.dsp.window.move({ monitor = mon }))
end

-- Resize
local rep = { repeating = true }
bind("SUPER + minus",         hl.dsp.window.resize({ x = -100, y = 0, relative = true }), rep)
bind("SUPER + equal",         hl.dsp.window.resize({ x = 100,  y = 0, relative = true }), rep)
bind("SUPER + SHIFT + minus", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), rep)
bind("SUPER + SHIFT + equal", hl.dsp.window.resize({ x = 0, y = 100,  relative = true }), rep)
bind("SUPER + mouse:272",     hl.dsp.window.drag(),   { mouse = true })
bind("SUPER + mouse:273",     hl.dsp.window.resize(), { mouse = true })

-- Workspaces
for i = 1, 9 do
    bind("SUPER + " .. i,         hl.dsp.focus({ workspace = i }))
    bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
for _, key in ipairs({ "Page_Down", "U", "mouse_down" }) do
    bind("SUPER + " .. key,        hl.dsp.focus({ workspace = "e+1" }))
    bind("SUPER + CTRL + " .. key, hl.dsp.window.move({ workspace = "e+1" }))
end
for _, key in ipairs({ "Page_Up", "I", "mouse_up" }) do
    bind("SUPER + " .. key,        hl.dsp.focus({ workspace = "e-1" }))
    bind("SUPER + CTRL + " .. key, hl.dsp.window.move({ workspace = "e-1" }))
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
