------------------------------------------------------------------------------
-- NavCopilot loader (DCS hook environment)
-- Install to: Saved Games\DCS\Scripts\Hooks\NavCopilot-hook.lua
-- Everything else lives in:   Saved Games\DCS\Scripts\NavCopilot\
--
-- On every mission load (when enabled = true in config.lua) it reads config.lua
-- and the theatre's beacons file, then injects them plus copilot.lua into the
-- mission scripting environment. No triggers or DO SCRIPT actions are needed in
-- the mission.
--
-- Enable/disable: set  enabled = true/false  in config.lua (takes effect on the
-- next mission load). Missions whose file name matches skipMissionNames are skipped.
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
-- Injection
------------------------------------------------------------------------------
local EXPORT_CODE = [[
function NavCopilotTune(payload)
  local d = GetDevice(0)
  local args = {38,39,40,41,42,43,44,51,52,53,54,155,164}
  local out = {}
  for _, a in ipairs(args) do out[#out+1] = a .. "=" .. string.format("%.4f", d:get_argument_value(a)) end
  log.write("NavCopilot", log.INFO, "TUNE REQUEST " .. payload .. " | " .. table.concat(out, " "))
end
]]
function inject_export() net.dostring_in("export", EXPORT_CODE) end

local lastPoll = 0
function callbacks.onSimulationFrame()
  if not NC_ACTIVE then return end
  local t = DCS.getRealTime()
  if t - lastPoll < 1 then return end
  lastPoll = t
  local r = net.dostring_in("mission", "return NavCopilot and NavCopilot.takeTune and NavCopilot.takeTune() or ''")
  if r and r ~= "" then net.dostring_in("export", string.format("NavCopilotTune(%q)", r)) end
end

local function injectAll()
  -- Only the machine that runs the mission can inject (single player, host, server).
  if DCS.isMultiplayer() and not DCS.isServer() then return end

  local cfg, cfgText = loadConfig()
  if cfg.enabled ~= true then nclog("disabled (enabled is not true in config.lua)"); return end

  local okn, mname = pcall(DCS.getMissionName)
  if okn and mname and cfg.skipMissionNames then
    for _, pat in ipairs(cfg.skipMissionNames) do
      if mname:find(pat) then nclog("skipping mission '" .. mname .. "' (matched " .. pat .. ")"); return end
    end
  end

  local core = readFile(ROOT .. "copilot.lua")
  if not core then nclog("copilot.lua not found in " .. ROOT); return end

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

  NC_ACTIVE = true
  inject_export()

end

local callbacks = {}
function callbacks.onMissionLoadEnd()
  NC_ACTIVE = false
  local ok, err = pcall(injectAll)
  if not ok then nclog("load failed: " .. tostring(err)) end
end
DCS.setUserCallbacks(callbacks)
nclog("hook installed")