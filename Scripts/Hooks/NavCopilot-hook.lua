------------------------------------------------------------------------------
-- NavCopilot loader (DCS hook environment)
-- Install to: Saved Games\DCS\Scripts\Hooks\NavCopilot-hook.lua
-- Everything else lives in:   Saved Games\DCS\Scripts\NavCopilot\
--
-- When enabled, on every mission load it reads config.lua and the theatre's
-- beacons file, then injects them plus copilot.lua into the mission scripting
-- environment. No triggers or DO SCRIPT actions are needed in the mission.
--
-- Enable/disable: a hotkey (config.lua: hotkey) opens a small popup window with
-- an Enable/Disable button (or toggles directly with hotkeyMode = "toggle").
-- The choice is saved in Scripts\NavCopilot\state.lua and survives restarts.
-- Default (no state file yet) is OFF; see defaultEnabled in config.lua.
--
-- Beacon data: copy each map's own beacons.lua (from the DCS install, e.g.
--   <DCS>\Mods\terrains\<Map>\beacons.lua) to
--   Saved Games\DCS\Scripts\NavCopilot\beacons\<Name>.lua
-- The file is run in a sandbox, so it can be used exactly as DCS ships it.
------------------------------------------------------------------------------

local ROOT = lfs.writedir() .. "Scripts\\NavCopilot\\"
local CHUNK = 60   -- beacons per injection call

local function nclog(msg) log.write("NavCopilot", log.INFO, tostring(msg)) end

local function readFile(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*all")
  f:close()
  return s
end

------------------------------------------------------------------------------
-- Theatre name (env.mission.theatre) -> file name in beacons\ (without .lua).
-- The theatre itself is tried first, then these aliases, then config.lua's
-- beaconFiles table (which wins over everything).
------------------------------------------------------------------------------
local ALIASES = {
  GermanyCW          = { "GermanyColdWar" },
  SinaiMap           = { "Sinai" },
  MarianaIslandsWWII = { "MarianasWWII" },
  TheChannel         = { "Channel", "TheChannel" },
}

-- Only the types NavCopilot can use. ILS / PRMG / standalone DME / broadcast
-- stations are landing aids or irrelevant and are dropped here.
local USEFUL = {
  VOR = true, VOR_DME = true, VORDME = true, VORTAC = true,
  TACAN = true, AIRPORT_TACAN = true,
  HOMER = true, AIRPORT_HOMER = true, AIRPORT_HOMER_WITH_MARKER = true,
  ILS_NEAR_HOMER = true, ILS_FAR_HOMER = true,
  RSBN = true,
}
local TYPE_FIX = { VORDME = "VOR_DME" }   -- one DCS beacon uses this spelling

-- Run a DCS beacons.lua in a sandbox and return its `beacons` table.
-- BEACON_TYPE_xxx constants become the plain string "xxx"; dofile/require are stubs.
local function loadBeaconFile(path)
  local text = readFile(path)
  if not text then return nil, "not found" end
  local env = {
    dofile  = function() end,
    require = function() return { translate = function(s) return s end } end,
  }
  setmetatable(env, { __index = function(_, k)
    if type(k) == "string" and k:sub(1, 12) == "BEACON_TYPE_" then return k:sub(13) end
    return nil
  end })
  local fn, err
  if setfenv then                                  -- DCS (Lua 5.1)
    fn, err = loadstring(text, "beacons")
    if fn then setfenv(fn, env) end
  else                                             -- Lua 5.2+ (offline tests)
    fn, err = load(text, "beacons", "t", env)
  end
  if not fn then return nil, err end
  local ok, e = pcall(fn)
  if not ok then return nil, e end
  if type(env.beacons) ~= "table" then return nil, "no 'beacons' table in file" end
  return env.beacons
end

local function num(v)
  v = tonumber(v)
  return v and string.format("%.7f", v) or "nil"
end

-- Converts one DCS beacon record to the compact form injected into the mission.
-- DCS gives frequency in Hz and position as { x = north, y = altitude, z = east }
-- in the same coordinate system the mission scripting uses, so no projection is needed.
local function convert(r)
  local t = r.type and tostring(r.type)
  t = t and (TYPE_FIX[t] or t)
  if not (t and USEFUL[t]) then return nil end
  local p = r.position
  if type(p) ~= "table" or not p[1] or not p[3] then return nil end
  local cs = r.callsign
  if cs == nil or cs == "" then cs = r.display_name or "" end
  return {
    type = t, callsign = tostring(cs), name = tostring(r.display_name or ""),
    mhz = r.frequency and tonumber(r.frequency) and (tonumber(r.frequency) / 1e6) or nil,
    channel = r.channel, x = p[1], h = p[2], z = p[3],
  }
end

local function beaconLua(r)
  return string.format("{type=%q,callsign=%q,name=%q,frequency_mhz=%s,channel=%s,x=%s,z=%s,h=%s}",
    r.type, r.callsign, r.name, num(r.mhz), num(r.channel), num(r.x), num(r.z), num(r.h))
end

local function inject(code)
  return net.dostring_in("mission", string.format("a_do_script(%q)", code))
end


local function loadConfig()
  local chunk = loadfile(ROOT .. "config.lua")
  if not chunk then return {}, nil end
  local ok, cfg = pcall(chunk)
  if ok and type(cfg) == "table" then return cfg, readFile(ROOT .. "config.lua") end
  nclog("config.lua error: " .. tostring(cfg))
  return {}, nil
end

local function theatreName()
  local ok, t = pcall(function() return DCS.getCurrentMission().mission.theatre end)
  if ok and t and t ~= "" then return t end
  local ok2, r = pcall(net.dostring_in, "mission", "return tostring(env.mission.theatre)")
  if ok2 and r and r ~= "" then return r end
  return nil
end

-- Returns the converted beacon list for a theatre, plus the file name used.
local function beaconsForTheatre(theatre, cfg)
  local names = {}
  local override = cfg.beaconFiles and cfg.beaconFiles[theatre]
  if override then names[#names + 1] = override end
  names[#names + 1] = theatre
  for _, a in ipairs(ALIASES[theatre] or {}) do names[#names + 1] = a end

  for _, name in ipairs(names) do
    local path = ROOT .. "beacons\\" .. name .. ".lua"
    if readFile(path) then
      local raw, err = loadBeaconFile(path)
      if not raw then
        nclog("could not read " .. name .. ".lua: " .. tostring(err))
        return {}, name
      end
      local list = {}
      for _, rec in ipairs(raw) do
        local c = convert(rec)
        if c then list[#list + 1] = c end
      end
      return list, name
    end
  end
  nclog("no beacon file for theatre '" .. theatre .. "' (tried: " .. table.concat(names, ", ") ..
        ") - radio nav help disabled. Add beacons\\<name>.lua or map it in config.lua beaconFiles.")
  return nil, nil
end

------------------------------------------------------------------------------
-- State (on/off), persisted in state.lua
------------------------------------------------------------------------------
local STATE_PATH = ROOT .. "state.lua"
local enabledNow = false          -- current on/off choice

local function loadState(cfg)
  local chunk = loadfile(STATE_PATH)
  if chunk then
    local ok, t = pcall(chunk)
    if ok and type(t) == "table" and t.enabled ~= nil then return t.enabled and true or false end
  end
  return cfg.defaultEnabled == true      -- no state file yet: OFF unless config says otherwise
end

local function saveState(on)
  local f = io.open(STATE_PATH, "w")
  if not f then nclog("could not write " .. STATE_PATH); return end
  f:write("-- Written by NavCopilot-hook.lua when you toggle it in game.\nreturn { enabled = " .. tostring(on) .. " }\n")
  f:close()
end

local function inMission()
  local ok, m = pcall(DCS.getCurrentMission)
  return ok and m ~= nil
end

-- Only the machine that runs the mission can inject (single player, host, server).
local function canInject()
  return not (DCS.isMultiplayer() and not DCS.isServer())
end

local function say(text)
  if inMission() and canInject() then
    inject(string.format("trigger.action.outText(%q, 8)", "NavCopilot: " .. text))
  end
end

------------------------------------------------------------------------------
-- Injection
------------------------------------------------------------------------------
-- force = true (user pressed the toggle) ignores skipMissionNames.
local function injectAll(force)
  local cfg, cfgText = loadConfig()
  if cfg.enabled == false then nclog("disabled in config.lua"); return false, "disabled in config.lua" end

  local okn, mname = pcall(DCS.getMissionName)
  if not force and okn and mname and cfg.skipMissionNames then
    for _, pat in ipairs(cfg.skipMissionNames) do
      if mname:find(pat) then nclog("skipping mission '" .. mname .. "' (matched " .. pat .. ")"); return false, "skipped" end
    end
  end

  local core = readFile(ROOT .. "copilot.lua")
  if not core then nclog("copilot.lua not found in " .. ROOT); return false, "copilot.lua not found" end

  -- 1) config
  if cfgText then
    inject("NAVCOPILOT_CONFIG = (function()\n" .. cfgText .. "\nend)()")
  else
    inject("NAVCOPILOT_CONFIG = {}")
  end

  -- 2) beacons for this theatre
  local theatre = theatreName()
  local count, used = 0, nil
  if theatre then
    local list
    list, used = beaconsForTheatre(theatre, cfg)
    if list then
      inject("NavCopilot = NavCopilot or {}\nNavCopilot.beaconsRaw = {}")
      local buf = {}
      local function flush()
        if #buf > 0 then
          inject("local B = NavCopilot.beaconsRaw\n" .. table.concat(buf, "\n"))
          buf = {}
        end
      end
      for _, rec in ipairs(list) do
        buf[#buf + 1] = "B[#B+1]=" .. beaconLua(rec)
        count = count + 1
        if #buf >= CHUNK then flush() end
      end
      flush()
    end
  end

  -- 3) the module itself
  inject(core)
  nclog(string.format("injected (theatre=%s, beacon file=%s, %d usable beacons)",
    tostring(theatre), tostring(used), count))
  return true
end

local function stopInMission()
  inject("if NavCopilot and NavCopilot.stop then NavCopilot.stop() end")
  nclog("stop requested")
end

------------------------------------------------------------------------------
-- Popup window + hotkey
------------------------------------------------------------------------------
local ui = { window = nil, failed = false, hotkey = nil, mode = "window" }

local function refreshUI()
  local w = ui.window
  if not w then return end
  local ok, err = pcall(function()
    w.txtStatus:setText(enabledNow and "Status: ENABLED" or "Status: DISABLED")
    w.btnToggle:setText(enabledNow and "Disable NavCopilot" or "Enable NavCopilot")
  end)
  if not ok then nclog("refreshUI failed: " .. tostring(err)) end
end

local function setEnabled(on)
  enabledNow = on and true or false
  saveState(enabledNow)
  nclog("toggled: " .. (enabledNow and "ON" or "OFF"))
  if inMission() and canInject() then
    if enabledNow then
      local ok, why = injectAll(true)
      if ok then say("enabled") else say("could not enable (" .. tostring(why) .. ")") end
    else
      stopInMission()
      say("disabled")
    end
  end
  refreshUI()
end

-- DCS only delivers a window's hotkeys while the window is *visible* (confirmed by
-- testing), so "hidden" really means parked out of sight but still visible to DCS.
-- hideMethod (config.lua): "offscreen" (default), "tiny" (1x1 px) or "hide" (setVisible(false);
-- the hotkey then only works while the popup is open).
local function setShown(on)
  local w = ui.window
  if not w then return end
  ui.shown = on and true or false
  if ui.hideMethod == "hide" then w:setVisible(ui.shown); return end
  w:setVisible(true)
  local b = ui.bounds
  if ui.shown then
    w:setBounds(b.x, b.y, b.w, b.h)
  elseif ui.hideMethod == "tiny" then
    w:setBounds(0, 0, 1, 1)
  else
    w:setBounds(-10000, -10000, b.w, b.h)
  end
end

local function onHotkey()
  nclog("hotkey fired (mode=" .. tostring(ui.mode) .. ")")
  if ui.mode == "toggle" or not ui.window then
    setEnabled(not enabledNow)
    return
  end
  local ok, err = pcall(function() setShown(not ui.shown) end)
  nclog("popup shown: " .. tostring(ui.shown) .. (ok and "" or (" (error: " .. tostring(err) .. ")")))
  refreshUI()
end

local function buildUI(cfg)
  if cfg.enabled == false then return end

  if not ui.window and not ui.failed then
    local ok, res = pcall(function()
      local DialogLoader = require("DialogLoader")
      return DialogLoader.spawnDialogFromFile(ROOT .. "ui\\NavCopilot.dlg", {})
    end)
    if ok and res then
      ui.window = res
      local ok2, err2 = pcall(function()
        ui.window.btnToggle:addMouseUpCallback(function() nclog("button: toggle"); setEnabled(not enabledNow) end)
        ui.window.btnClose:addMouseUpCallback(function() nclog("button: close"); setShown(false) end)
        ui.hideMethod = cfg.hideMethod or "offscreen"
        local okb, bx, by, bw, bh = pcall(function() return ui.window:getBounds() end)
        if okb and bw and bh then ui.bounds = { x = bx, y = by, w = bw, h = bh }
        else ui.bounds = { x = 80, y = 80, w = 320, h = 150 } end
        setShown(cfg.windowStartsVisible == true)
        nclog("popup created, hideMethod=" .. ui.hideMethod .. ", shown=" .. tostring(ui.shown))
      end)
      if not ok2 then nclog("popup widgets could not be wired: " .. tostring(err2)) end
      nclog("popup window created")
    else
      ui.failed = true
      nclog("popup window could not be created: " .. tostring(res) ..
            " (no hotkey available; set hotkey in config.lua only works with the window)")
    end
  end

  if ui.window then
    -- hotkey may be one string or a list. Spelling/case doesn't matter to DCS.
    local want = cfg.hotkey or "Ctrl+Shift+N"
    local keys = {}
    if type(want) == "table" then
      for _, k in ipairs(want) do keys[#keys + 1] = k end
    else
      keys[1] = want
    end
    ui.mode = (cfg.hotkeyMode == "toggle") and "toggle" or "window"
    for _, old in ipairs(ui.keys or {}) do
      pcall(function() ui.window:removeHotKeyCallback(old) end)
    end
    ui.keys = {}
    for _, k in ipairs(keys) do
      local ok, err = pcall(function()
        ui.window:addHotKeyCallback(k, function() nclog("hotkey pressed: " .. k); onHotkey() end)
      end)
      if ok then
        ui.keys[#ui.keys + 1] = k
        nclog("hotkey bound: " .. k .. " (mode=" .. ui.mode .. ")")
      else
        nclog("could not bind hotkey '" .. k .. "': " .. tostring(err))
      end
    end
    refreshUI()
  end
end

------------------------------------------------------------------------------
-- DCS callbacks
------------------------------------------------------------------------------
local function onLoadEnd()
  local cfg = loadConfig()
  enabledNow = loadState(cfg)

  local okui, errui = pcall(buildUI, cfg)
  if not okui then nclog("buildUI failed: " .. tostring(errui)) end

  if not canInject() then return end
  if not enabledNow then nclog("NavCopilot is OFF (toggle with the hotkey)"); return end
  injectAll(false)
end

local callbacks = {}
function callbacks.onMissionLoadEnd()
  local ok, err = pcall(onLoadEnd)
  if not ok then nclog("load failed: " .. tostring(err)) end
end
DCS.setUserCallbacks(callbacks)
nclog("hook installed")