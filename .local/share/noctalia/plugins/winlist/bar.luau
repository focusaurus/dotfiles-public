--!nonstrict
-- Window list bar widget: one clickable row per window, newest state from the
-- service on "winlist.state". Designed for a side bar; on a horizontal bar it
-- falls back to a compact row.

-- Show every monitor's windows on every sidebar (like the eww sidebar).
-- Set to false to show only the windows on this bar's monitor.
local SHOW_ALL_OUTPUTS = true
-- A bar cannot scroll, so cap the rows to keep the bottom widgets on screen.
local MAX_ROWS = 40
-- Rows must fit inside the bar thickness (180px in ~/.config/noctalia/config.toml)
local ROW_WIDTH = 168

local snapshot = { available = false, items = {} }
local nonce = 0

local function focusWindow(id)
  nonce += 1
  noctalia.state.set("winlist.request", { window = id, nonce = nonce })
end

local function rowFor(item)
  local text = item.title
  if item.emoji ~= "" then
    text = item.emoji .. " " .. text
  end
  local fill = "surface_container"
  local color = "on_surface"
  if item.active then
    fill = "primary"
    color = "on_primary"
  elseif item.urgent then
    fill = "error"
    color = "on_error"
  end
  return ui.row({
    key = item.id,
    width = ROW_WIDTH,
    fill = fill,
    radius = 4,
    paddingH = 6,
    paddingV = 2,
    align = "center",
    tooltip = item.app_id .. " " .. item.title,
    onClick = function()
      focusWindow(item.id)
    end,
  }, {
    ui.label({ text = text, color = color, maxLines = 1, maxWidth = ROW_WIDTH - 12 }),
  })
end

local function separator(key)
  return ui.row({ key = key, width = ROW_WIDTH, height = 1, fill = "outline_variant" }, {})
end

local function render()
  if snapshot.available ~= true then
    barWidget.setVisible(false)
    return
  end
  barWidget.setVisible(true)

  local myOutput = barWidget.outputName()
  local children = {}
  local count = 0
  for _, item in ipairs(snapshot.items) do
    if SHOW_ALL_OUTPUTS or item.output == myOutput then
      if count >= MAX_ROWS then
        break
      end
      table.insert(children, rowFor(item))
      if item.last_in_workspace then
        table.insert(children, separator("sep-" .. item.id))
      end
      count += 1
    end
  end

  if barWidget.isVertical() then
    barWidget.render(ui.column({ gap = 2, align = "stretch" }, children))
  else
    barWidget.render(ui.row({ gap = 4, align = "center" }, children))
  end
end

-- Draw only from update(). A barWidget.render() called from a state.watch
-- callback is not laid out until the next tick, which showed as a glitchy
-- half-drawn list. The watch just marks the list dirty; update() polls the
-- flag (cheap) and draws once. Redraws also happen when this bar's output
-- changes (monitor hotplug), which matters with SHOW_ALL_OUTPUTS = false.
local dirty = true
local renderedSignature = nil
local lastOutput = nil

noctalia.state.watch("winlist.state", function(value)
  if type(value) ~= "table" then
    return
  end
  snapshot = value
  if value.signature == nil or value.signature ~= renderedSignature then
    dirty = true
  end
end)

function update()
  noctalia.setUpdateInterval(100)
  local output = barWidget.outputName()
  if output ~= lastOutput then
    lastOutput = output
    dirty = true
  end
  if not dirty then
    return
  end
  dirty = false
  renderedSignature = snapshot.signature
  render()
end

snapshot = noctalia.state.get("winlist.state") or snapshot
