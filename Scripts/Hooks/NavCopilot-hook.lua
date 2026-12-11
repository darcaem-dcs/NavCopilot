------------------------------------------------------------------------------
-- NavCopilot loader (DCS hook environment)
-- Install to: Saved Games\DCS\Scripts\Hooks\NavCopilot-hook.lua
-- Everything else lives in:   Saved Games\DCS\Scripts\NavCopilot\
--
-- On every mission load it reads config.lua and beacons\<Theatre>.json, then
-- injects them plus copilot.lua into the mission scripting environment.
-- No triggers or DO SCRIPT actions are needed in the mission.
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

-- Minimal JSON decoder (enough for the beacon files: arrays of flat objects).
local function jsonDecode(s)
  local pos = 1
  local function ws() pos = s:find("%S", pos) or (#s + 1) end
  local value

  local ESC = { n = "\n", t = "\t", r = "\r", b = "\b", f = "\f", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
  local function str()
    local out, i = {}, pos + 1
    while true do
      local c = s:sub(i, i)
      if c == '"' then
        pos = i + 1
        return table.concat(out)
      elseif c == "\\" then
        local n = s:sub(i + 1, i + 1)
        if n == "u" then
          local cp = tonumber(s:sub(i + 2, i + 5), 16) or 63
          out[#out + 1] = (cp < 128) and string.char(cp) or "?"
          i = i + 6
        else
          out[#out + 1] = ESC[n] or n
          i = i + 2
        end
      elseif c == "" then
        error("unterminated string")
      else
        out[#out + 1] = c
        i = i + 1
      end
    end
  end

  function value()
    ws()
    local c = s:sub(pos, pos)
    if c == "{" then
      local t = {}
      pos = pos + 1
      ws()
      if s:sub(pos, pos) == "}" then pos = pos + 1; return t end
      while true do
        ws()
        local k = str()
        ws()
        pos = pos + 1                       -- ':'
        t[k] = value()
        ws()
        local d = s:sub(pos, pos)
        pos = pos + 1
        if d == "}" then return t end
        if d ~= "," then error("bad object at " .. pos) end
      end
    elseif c == "[" then
      local t = {}
      pos = pos + 1
      ws()
      if s:sub(pos, pos) == "]" then pos = pos + 1; return t end
      while true do
        t[#t + 1] = value()
        ws()
        local d = s:sub(pos, pos)
        pos = pos + 1
        if d == "]" then return t end
        if d ~= "," then error("bad array at " .. pos) end
      end
    elseif c == '"' then
      return str()
    elseif s:sub(pos, pos + 3) == "null" then
      pos = pos + 4
      return nil
    elseif s:sub(pos, pos + 3) == "true" then
      pos = pos + 4
      return true
    elseif s:sub(pos, pos + 4) == "false" then
      pos = pos + 5
      return false
    else
      local num = s:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
      if not num or num == "" then error("unexpected character at " .. pos) end
      pos = pos + #num
      return tonumber(num)
    end
  end

  return value()
end

local function num(v)
  v = tonumber(v)
  return v and string.format("%.7f", v) or "nil"
end

local function beaconLua(r)
  return string.format("{type=%q,callsign=%q,name=%q,frequency_mhz=%s,channel=%s,lat=%s,lon=%s}",
    tostring(r.type), tostring(r.callsign or ""), tostring(r.name or ""),
    num(r.frequency_mhz), num(r.channel), num(r.lat), num(r.lon))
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

local function load()
  -- Only the machine that runs the mission can inject (single player, host, server).
  if DCS.isMultiplayer() and not DCS.isServer() then return end

  local cfg, cfgText = loadConfig()
  if cfg.enabled == false then nclog("disabled in config.lua"); return end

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
  local count = 0
  if theatre then
    local raw = readFile(ROOT .. "beacons\\" .. theatre .. ".json")
    if raw then
      local ok, list = pcall(jsonDecode, raw)
      if ok and type(list) == "table" then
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
      else
        nclog("could not parse beacons for " .. theatre .. ": " .. tostring(list))
      end
    else
      nclog("no beacon file for theatre " .. theatre .. " (radio nav help disabled)")
    end
  end

  -- 3) the module itself
  inject(core)
  nclog(string.format("injected (theatre=%s, %d beacons)", tostring(theatre), count))
end

local callbacks = {}
function callbacks.onMissionLoadEnd()
  local ok, err = pcall(load)
  if not ok then nclog("load failed: " .. tostring(err)) end
end
DCS.setUserCallbacks(callbacks)
nclog("hook installed")
