--!nonstrict
-- Window list service: the only entry that talks to Umbriel.
--
-- Umbriel sends full snapshots of "windows" and "workspaces" on every change.
-- We keep the latest of each, build one sorted, decorated list, and publish it
-- on "winlist.state" for every bar instance to render.

local windows = {}
local workspaces = {}
local available = false
local lastSignature = nil

-- ---------------------------------------------------------------------------
-- Emoji and title rules (ported from ~/.config/eww/windows.sh)

local function has(s, needles)
  for _, n in ipairs(needles) do
    if string.find(s, n, 1, true) then
      return true
    end
  end
  return false
end

local function startsWith(s, prefix)
  return string.sub(s, 1, #prefix) == prefix
end

local function emojiFor(appId, title)
  if appId == nil or appId == "" then
    return ""
  end
  local app = string.lower(appId)
  local t = string.lower(title or "")
  if has(app, { "firefox" }) then
    if startsWith(title, "main:") then return "🌎" end
    if startsWith(title, "calendar:") then return "📅" end
    if startsWith(title, "music:") then return "🎵" end
    if startsWith(title, "trello:") then return "✅" end
    if startsWith(title, "linear:") then return "✅" end
    return "🌐"
  end
  if has(app, { "chrom" }) then return "🌍" end
  if has(app, { "zen" }) then return "🐵" end
  if has(app, { "code", "zed" }) then return "💻" end
  if has(app, { "vim", "nvim" }) then return "📝" end
  if has(app, { "terminal", "kitty", "alacritty", "wezterm", "xterm", "ghostty" }) then return "🖥️" end
  if has(app, { "dolphin", "nautilus", "thunar", "pcmanfm" }) then return "📁" end
  if has(app, { "slack", "discord" }) then return "💬" end
  if has(app, { "1password", "onepassword" }) then return "🔑" end
  if has(app, { "spotify", "rhythmbox", "ario", "clementine", "euphonica" }) then return "🎵" end
  if has(app, { "vlc", "mpv", "totem" }) then return "🎬" end
  if has(t, { "gofi" }) then return "🔃" end
  if has(app, { "localsend" }) then return "📦" end
  if has(app, { "libreoffice", "writer", "calc", "gedit", "xournalpp" }) then return "📄" end
  if has(app, { "thunderbird", "evolution", "mail" }) then return "📧" end
  if has(app, { "freecad" }) then return "🧊" end
  if has(app, { "bambu", "orca", "slicer" }) then return "🖨️" end
  if has(app, { "obsidian" }) then return "🪨" end
  if has(app, { "zoom" }) then return "📞" end
  return ""
end

local function titleFor(appId, title)
  title = title or ""
  if appId == nil or appId == "" then
    return title
  end
  local app = string.lower(appId)
  if has(app, { "bambu" }) then return "bambu: " .. title end
  if has(app, { "snapmaker" }) then return "snapmaker: " .. title end
  if has(app, { "1password", "onepassword" }) then
    return "1password: " .. string.gsub(title, " — 1Password$", "")
  end
  if has(app, { "obsidian" }) then
    return "obsidian: " .. string.gsub(title, " %- Obsidian [%d%.]+$", "")
  end
  if has(app, { "slack" }) then
    return "slack: " .. string.gsub(title, " %- Slack$", "")
  end
  if has(app, { "freecad" }) then
    local cleaned = string.gsub(title, " %- FreeCAD [%d%.]+$", "")
    cleaned = string.gsub(cleaned, "^%s+", "")
    return "freecad: " .. cleaned
  end
  return title
end

-- ---------------------------------------------------------------------------
-- App icons: resolved with the same desktop-entry/icon-theme lookup as the
-- built-in taskbar. A miss scans the filesystem, so cache by app id (misses too).

local ICON_PX = 32 -- theme size to pick; the bar draws it smaller, so HiDPI stays crisp
local iconCache = {}

-- Windows whose app id matches no desktop entry: app id -> name to look up.
-- MuseScore's AppImage reports "MuseScore4" but ships StartupWMClass=mscore4portable.
local ICON_ALIASES = {
  MuseScore4 = "mscore4portable",
}

-- Firefox windows used as site-specific browsers (title prefix set per
-- window) keep their emoji instead of the generic Firefox icon.
local SSB_PREFIXES = { "calendar:", "music:", "linear:" }

local function isSiteSpecific(appId, title)
  if appId == nil or not has(string.lower(appId), { "firefox" }) then
    return false
  end
  for _, prefix in ipairs(SSB_PREFIXES) do
    if startsWith(title or "", prefix) then
      return true
    end
  end
  return false
end

local function iconFor(appId, title)
  if appId == nil or appId == "" or isSiteSpecific(appId, title) then
    return ""
  end
  local cached = iconCache[appId]
  if cached == nil then
    cached = noctalia.appIconPath(ICON_ALIASES[appId] or appId, ICON_PX) or ""
    iconCache[appId] = cached
  end
  return cached
end

-- ---------------------------------------------------------------------------
-- Sorting and publishing

local function publish()
  -- Workspace order: by output name, then workspace index (stable across ids)
  local wsInfo = {}
  for _, ws in ipairs(workspaces) do
    wsInfo[ws.id] = ws
  end

  local items = {}
  for _, w in ipairs(windows) do
    local ws = wsInfo[w.workspace] or {}
    table.insert(items, {
      id = w.id,
      app_id = w.app_id or "",
      title = titleFor(w.app_id, w.title),
      icon = iconFor(w.app_id, w.title),
      emoji = emojiFor(w.app_id, w.title or ""),
      -- Highlight the window holding focus on the focused workspace. `active`
      -- (keyboard focus) goes false whenever a shell panel takes focus.
      active = w.focused == true and ws.focused == true,
      urgent = w.urgent == true,
      output = w.output or "",
      workspace = w.workspace or "",
      ws_index = ws.index or 0,
      ws_name = ws.name or "",
      column = w.column or 0,
      row = w.row or 0,
      floating = w.floating == true,
      scratchpad = w.scratchpad or "",
      minimized = w.minimized == true,
    })
  end

  table.sort(items, function(a, b)
    if a.output ~= b.output then return a.output < b.output end
    if a.ws_index ~= b.ws_index then return a.ws_index < b.ws_index end
    if a.column ~= b.column then return a.column < b.column end
    if a.row ~= b.row then return a.row < b.row end
    return a.id < b.id
  end)

  -- Mark the last window of each workspace so the bar can draw a separator
  for i, item in ipairs(items) do
    local nextItem = items[i + 1]
    item.last_in_workspace = nextItem == nil or nextItem.workspace ~= item.workspace
  end

  -- Umbriel resends the whole snapshot for any change, including geometry
  -- (x/y/w/h) while columns scroll. Only publish when something the bar
  -- actually shows has changed, so bars don't redraw for invisible updates.
  local parts = { tostring(available) }
  for _, item in ipairs(items) do
    table.insert(parts, table.concat({
      item.id, item.icon, item.emoji, item.title, item.app_id, item.output,
      tostring(item.active), tostring(item.urgent), tostring(item.last_in_workspace),
    }, "\31"))
  end
  local signature = table.concat(parts, "\30")
  if signature == lastSignature then
    return
  end
  lastSignature = signature

  noctalia.state.set("winlist.state", { available = available, items = items, signature = signature })
end

local function onEvent(event, data)
  if event == "reset" then
    available = false
    windows = {}
    workspaces = {}
    publish()
    return
  end
  if event == "windows" and type(data) == "table" then
    windows = data
  elseif event == "workspaces" and type(data) == "table" then
    workspaces = data
  else
    return
  end
  available = true
  publish()
end

-- Focus requests from the bar: { window = "<id>", nonce = n }
noctalia.state.watch("winlist.request", function(value)
  if type(value) ~= "table" or type(value.window) ~= "string" then
    return
  end
  local accepted = noctalia.umbriel.action({ action = "window-focus", window = value.window }, function(ok, err)
    if not ok then
      noctalia.notifyError("Window list: focus failed", err)
    end
  end)
  if not accepted then
    noctalia.notifyError("Window list: focus request not sent")
  end
end)

publish()
if noctalia.compositor.name() == "umbriel" then
  noctalia.compositor.subscribe({ events = { "windows", "workspaces" } }, onEvent)
end
