-- One dot per window in the current workspace's strip (Personal/Work).
-- hyprland.lua works out the state and pushes it here as "<focused>|<window>,<window>,...",
-- in strip order, using window addresses ("none" when the workspace is empty).

local SIZE = 9

local function render(payload)
  local active, list = string.match(payload or "", "^(%w+)|([%w,]+)$")
  if not active then return end

  local dots = {}
  for id in string.gmatch(list, "%w+") do
    local current = id == active
    table.insert(dots, ui.box({
      key = "window-" .. id,
      width = current and SIZE * 2.2 or SIZE,
      height = SIZE,
      radius = SIZE / 2,
      fill = current and "primary" or "on_surface/0.45",
      onClick = function()
        if id ~= "none" then
          noctalia.runAsync({ "hyprctl", "dispatch", 'hl.dsp.focus({ window = "address:' .. id .. '" })' })
        end
      end,
    }))
  end

  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({ gap = 6, align = "center" }, dots))
end

function onIpc(event, payload)
  if event == "windows" then render(payload) end
end

-- Ask for the state on start (and now and then, in case a push was missed).
noctalia.setUpdateInterval(30000)
function update()
  noctalia.runAsync({ "hyprctl", "eval", "push_dots()" })
end
