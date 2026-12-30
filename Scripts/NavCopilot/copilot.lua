------------------------------------------------------------------------------
-- NavCopilot core  v0.1.0
-- Runs inside the DCS *mission scripting* environment. It is injected by
-- Scripts/Hooks/NavCopilot-hook.lua, so no triggers/scripts are needed in the
-- mission editor.
--
-- What it does: reads the player group's route (env.mission), compares it with
-- the aircraft position and gives "copilot style" guidance through the F10 menu.
-- Radio-nav advice (ADF / VOR / TACAN / RSBN) only uses instruments that the
-- aircraft type actually has (see CFG.aircraft).
--
-- Conventions: all positions are {x = north, z = east} in metres (DCS Vec3).
-- Bearings computed internally are TRUE; everything spoken is MAGNETIC.
------------------------------------------------------------------------------

if NavCopilot and NavCopilot.started then
  env.info("NavCopilot: already loaded, ignoring second load")
  return
end

NavCopilot = NavCopilot or {}
local NC = NavCopilot
NC.version = "0.1.0"
NC.started = true
NC.speechHandlers = {}   -- future TTS: NC.addSpeechHandler(function(state, text) ... end)
NC.statesByUnit   = {}
NC.statesByGroup  = {}
NC.menus          = {}
NC.ignored        = {}
NC.routeOverrides = {}
NC.beacons        = {}
NC.airbases       = {}
NC.beaconsRaw     = NC.beaconsRaw or {}   -- filled by the hook before this file runs

function NC.takeTune()
  local t = NC.pendingTune
  NC.pendingTune = nil
  return t or ""
end

local DEG = 180 / math.pi

local function log(msg) env.info("NavCopilot: " .. tostring(msg)) end

------------------------------------------------------------------------------
-- Configuration (defaults, overridden by Scripts/NavCopilot/config.lua)
------------------------------------------------------------------------------
local function deepMerge(dst, src)
  for k, v in pairs(src) do
    if type(v) == "table" and type(dst[k]) == "table" then
      deepMerge(dst[k], v)
    else
      dst[k] = v
    end
  end
  return dst
end

local CFG = deepMerge({
  helicoptersOnly    = true,    -- menu only for helicopters (plus includeTypes)
  includeTypes       = {},      -- e.g. { ["A-10C"] = true }
  excludeTypes       = {},      -- e.g. { ["Ka-50"] = true }
  announceReady      = true,    -- short "navigator ready" message at spawn
  autoCallouts       = false,   -- default state of the F10 toggle
  autoRepeatSeconds  = 60,      -- min time between off-course callouts
  messageSeconds     = 20,
  tickSeconds        = 5,
  onCourseMeters     = 370,     -- ~0.2 nm: inside this we call it "on course"
  autoXteMeters      = 1852,    -- auto callout when further off than this (1 nm)
  directAboveMeters  = 9260,    -- further off than this (5 nm): recommend direct
  maxIntercept       = 40,      -- max intercept angle, degrees
  reachRadiusMeters  = 800,     -- waypoint "reached" radius (grows with speed)
  radioUsefulMeters  = 30000,   -- a station this close to the remaining track or the waypoint is "useful"
  radioHomeMeters    = 5500,    -- station this close to the waypoint: just home on it
  waypointNumberOffset = 1,     -- spoken number = route index - offset (editor WP0 = start)
  units              = nil,     -- force "imperial" or "metric" for every aircraft
  magVarOverride     = nil,     -- degrees, east positive; overrides the table below
  -- Approximate magnetic variation (east positive). Adjust to taste.
  magVar = {
    Caucasus = 6, Nevada = 12, PersianGulf = 2, Syria = 5, MarianaIslands = 2,
    Falklands = -4, Normandy = -10, TheChannel = -10, SinaiMap = 5,
    Kola = 10, Afghanistan = 3, Iraq = 4, GermanyCW = 0,
  },
  -- Instruments are sets so config.lua can switch one off with VOR = false.
  aircraft = {
    ["UH-1H"]    = { instruments = { ADF = true, VOR = true }, units = "imperial" },
    ["Mi-8MT"]   = { instruments = { ADF = true },             units = "metric" },
    ["Mi-24P"]   = { instruments = { ADF = true },             units = "metric" },
    ["Ka-50"]    = { instruments = { ADF = true },             units = "metric" },
    ["Ka-50_3"]  = { instruments = { ADF = true },             units = "metric" },
    ["A-10C"]    = { instruments = { ADF = true, VOR = true, TACAN = true }, units = "imperial" },
    ["A-10C_2"]  = { instruments = { ADF = true, VOR = true, TACAN = true }, units = "imperial" },
    ["F-16C_50"] = { instruments = { TACAN = true },           units = "imperial" },
  },
  defaultAircraft = { instruments = {}, units = "imperial" },
}, NAVCOPILOT_CONFIG or {})
NC.cfg = CFG

------------------------------------------------------------------------------
-- Beacon classification
------------------------------------------------------------------------------
-- Which instrument can use which beacon type. ILS/PRMG/glideslope/standalone DME
-- are ignored on purpose (landing aids, not navigation).
local RANGE_M = {            -- maximum useful range, metres
  VOR = 150000, TACAN = 150000, RSBN = 150000,
  HOMER = 60000, AIRPORT_HOMER = 60000,
  ILS_NEAR_HOMER = 25000, ILS_FAR_HOMER = 40000,
}

local function kindsFor(rec)
  local t = rec.type
  local k = {}
  if t == "VOR" or t == "VOR_DME" then
    if rec.frequency_mhz then k.VOR = true end
  elseif t == "VORTAC" then
    if rec.frequency_mhz then k.VOR = true end
    if rec.channel then k.TACAN = true end
  elseif t == "TACAN" or t == "AIRPORT_TACAN" then
    if rec.channel then k.TACAN = true end
  elseif t == "HOMER" or t == "AIRPORT_HOMER" or t == "ILS_NEAR_HOMER" or t == "ILS_FAR_HOMER" then
    if rec.frequency_mhz then k.ADF = true end
  elseif t == "RSBN" then
    if rec.channel then k.RSBN = true end
  end
  if next(k) then return k end
  return nil
end

------------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------------
local function angDiff(a, b)            -- signed b - a, in (-180, 180]
  return (b - a + 180) % 360 - 180
end

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end

local function dist(a, b)
  local dx, dz = b.x - a.x, b.z - a.z
  return math.sqrt(dx * dx + dz * dz)
end

local function brg(a, b)                -- true bearing a -> b
  return (math.atan2(b.z - a.z, b.x - a.x) * DEG) % 360
end

local MAGVAR = 0
local function toMag(trueDeg) return (trueDeg - MAGVAR) % 360 end

local function fmtHdg(deg)
  local h = math.floor(deg + 0.5) % 360
  if h == 0 then h = 360 end
  return string.format("%03d", h)
end
local function fmtMag(trueDeg) return fmtHdg(toMag(trueDeg)) end

local function cardinal(deg)
  local n = { "north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest" }
  return n[math.floor((deg + 22.5) / 45) % 8 + 1]
end

local function fmtDist(m, sys)
  if sys == "metric" then
    if m < 100 then return "less than 100 meters" end
    if m < 1000 then return string.format("%d meters", math.floor(m / 100 + 0.5) * 100) end
    return string.format("%.1f kilometers", m / 1000)
  end
  local nm = m / 1852
  if nm < 0.25 then return "less than a quarter mile" end
  if nm < 10 then return string.format("%.1f miles", nm) end
  return string.format("%d miles", math.floor(nm + 0.5))
end

local function fmtAlt(m, sys)
  if sys == "metric" then return string.format("%d meters", math.floor(m / 10 + 0.5) * 10) end
  local ft = m * 3.28084
  local step = ft < 1000 and 50 or 100
  return string.format("%d feet", math.floor(ft / step + 0.5) * step)
end

local function fmtTime(sec)
  if not sec or sec ~= sec or sec == math.huge or sec < 0 then return nil end
  local min = sec / 60
  if min < 1 then return "less than a minute" end
  if min < 1.5 then return "about a minute" end
  if min < 100 then return string.format("about %d minutes", math.floor(min + 0.5)) end
  return string.format("about %.1f hours", min / 60)
end

------------------------------------------------------------------------------
-- Beacons / airbases (initialised lazily on the first tick, when the world exists)
------------------------------------------------------------------------------
local function initWorld()
  local theatre = env.mission and env.mission.theatre or "?"
  MAGVAR = CFG.magVarOverride or CFG.magVar[theatre] or 0
  log(string.format("theatre=%s magVar=%s", tostring(theatre), tostring(MAGVAR)))

  pcall(function()
    for _, ab in ipairs(world.getAirbases()) do
      local okd, desc = pcall(function() return ab:getDesc() end)
      if okd and desc and desc.category == Airbase.Category.AIRDROME then
        local p = ab:getPoint()
        NC.airbases[#NC.airbases + 1] = { name = ab:getName(), x = p.x, z = p.z }
      end
    end
  end)

  local n = 0
  for _, rec in ipairs(NC.beaconsRaw) do
    local kinds = kindsFor(rec)
    if kinds and rec.x and rec.z then
      local v = { x = rec.x, z = rec.z }
      do
        local okh, h = true, rec.h
        local b = {
          ident = tostring(rec.callsign or "?"), type = rec.type, kinds = kinds,
          freq = rec.frequency_mhz, chan = rec.channel,
          x = v.x, z = v.z, h = (okh and h) or 0,
        }
        -- The extracted "name" field is unreliable, so label by nearest airfield.
        local best, bd = nil, 15000
        for _, ab in ipairs(NC.airbases) do
          local d = dist(b, ab)
          if d < bd then best, bd = ab.name, d end
        end
        b.near = best
        NC.beacons[#NC.beacons + 1] = b
        n = n + 1
      end
    end
  end
  log(string.format("%d usable navaids, %d airbases", n, #NC.airbases))
  NC.inited = true
end

------------------------------------------------------------------------------
-- Output
------------------------------------------------------------------------------
local function sayTo(st, text, seconds)
  trigger.action.outTextForGroup(st.groupId, "Navigator: " .. text, seconds or CFG.messageSeconds)
  for _, h in ipairs(NC.speechHandlers) do pcall(h, st, text) end
end

function NC.addSpeechHandler(fn) NC.speechHandlers[#NC.speechHandlers + 1] = fn end

------------------------------------------------------------------------------
-- Flight plan
------------------------------------------------------------------------------
local function dictName(k)
  if not k or k == "" then return "" end
  local ok, v = pcall(env.getValueDictByKey, k)
  if ok and v and v ~= "" and v ~= k then return v end
  if type(k) == "string" and not k:find("^DictKey_") then return k end
  return ""
end

local function loadRouteFromMission(groupId)
  local m = env.mission
  if not (m and m.coalition) then return nil end
  for _, coal in pairs(m.coalition) do
    for _, country in pairs(coal.country or {}) do
      for _, cat in ipairs({ "helicopter", "plane" }) do
        local c = country[cat]
        if c and c.group then
          for _, g in pairs(c.group) do
            if g.groupId == groupId and g.route and g.route.points then
              local pts = {}
              for i, p in ipairs(g.route.points) do
                pts[#pts + 1] = { x = p.x, z = p.y, alt = p.alt, speed = p.speed,
                                  name = dictName(p.name), idx = i }
              end
              return pts
            end
          end
        end
      end
    end
  end
  return nil
end

-- External API: other scripts (e.g. AEM Commander) can supply a route.
-- points = { {x=north, z=east, alt=, name=}, ... }  (DCS coordinates, metres)
function NC.rebuildMenu(st) if NC._buildMenu then NC._buildMenu(st) end end

function NC.setRoute(groupName, points)
  NC.routeOverrides[groupName] = points
  local g = Group.getByName(groupName)
  if g then
    local st = NC.statesByGroup[g:getID()]
    if st then
      st.route, st.nextIdx, st.direct, st.finished = points, 2, nil, false
      if NC.menus[st.groupId] then NC.menus[st.groupId].size = -1 end
      NC.rebuildMenu(st)
    end
  end
end

-- Back to the route authored in the mission editor. loadFn is set below.
function NC.clearRoute(groupName)
  NC.routeOverrides[groupName] = nil
  local g = Group.getByName(groupName)
  local st = g and NC.statesByGroup[g:getID()]
  if st then
    st.route, st.nextIdx, st.direct, st.finished = NC.loadRoute(g:getID()), 2, nil, false
    if NC.menus[st.groupId] then NC.menus[st.groupId].size = -1 end
    NC.rebuildMenu(st)
  end
end
NC.loadRoute = loadRouteFromMission

local function wpLabel(st, idx)
  local wp = st.route[idx]
  local num = idx - CFG.waypointNumberOffset
  if wp and wp.name and wp.name ~= "" then
    return string.format("waypoint %d, %s", num, wp.name)
  end
  return string.format("waypoint %d", num)
end

------------------------------------------------------------------------------
-- Flight data and geometry
------------------------------------------------------------------------------
local function flightData(u)
  local p, pos, vel = u:getPoint(), u:getPosition(), u:getVelocity()
  local hdg = (math.atan2(pos.x.z, pos.x.x) * DEG) % 360
  local gs = math.sqrt(vel.x * vel.x + vel.z * vel.z)
  local trk = hdg
  if gs > 2 then trk = (math.atan2(vel.z, vel.x) * DEG) % 360 end
  local okh, ground = pcall(land.getHeight, { x = p.x, y = p.z })
  return { x = p.x, z = p.z, alt = p.y, agl = p.y - ((okh and ground) or 0),
           hdg = hdg, trk = trk, gs = gs, vn = vel.x, ve = vel.z }
end

local function legGeometry(st, f)
  local wp = st.route[st.nextIdx]
  local from = st.direct or st.route[st.nextIdx - 1]
  local g = { wp = wp, dist = dist(f, wp), brgTrue = brg(f, wp) }
  if f.gs > 5 then g.ete = g.dist / f.gs end
  if from then
    local legLen = dist(from, wp)
    if legLen > 50 then
      local un, ue = (wp.x - from.x) / legLen, (wp.z - from.z) / legLen
      local rn, re = f.x - from.x, f.z - from.z
      g.course = brg(from, wp)
      g.legLen = legLen
      g.along  = rn * un + re * ue
      g.xte    = -rn * ue + re * un        -- positive = right of course
      g.xrate  = -f.vn * ue + f.ve * un    -- positive = moving right
    end
  end
  return g
end

-- Heading to fly (true), including wind correction from the drift angle.
local function steerHeading(trackToFly, f)
  local drift = 0
  if f.gs > 10 then drift = clamp(angDiff(f.hdg, f.trk), -30, 30) end
  return (trackToFly - drift) % 360
end

local function turnPhrase(f, hdgTrue)
  local turn = angDiff(f.hdg, hdgTrue)
  local hm = fmtMag(hdgTrue)
  if math.abs(turn) < 5 then return "hold heading " .. hm end
  return string.format("turn %s heading %s", turn > 0 and "right" or "left", hm)
end

------------------------------------------------------------------------------
-- Advice builders
------------------------------------------------------------------------------
local function courseAdvice(st, f, g, forceDirect)
  local sys = st.units
  local label = wpLabel(st, st.nextIdx)
  local eteTxt = fmtTime(g.ete)
  local tail = string.format("%s is %s ahead%s.", label:gsub("^%l", string.upper),
                             fmtDist(g.dist, sys), eteTxt and (", " .. eteTxt) or "")

  -- No leg reference, very close to the waypoint, or already past it: go direct.
  if forceDirect or not g.xte or g.dist < 1500 or g.along > g.legLen then
    local hdg = steerHeading(g.brgTrue, f)
    local bearingTxt = ""
    if math.abs(angDiff(g.brgTrue, hdg)) > 2 then bearingTxt = ", bearing " .. fmtMag(g.brgTrue) end
    return string.format("Direct to %s: %s%s. %s", label, turnPhrase(f, hdg), bearingTxt, tail)
  end

  local off = math.abs(g.xte)
  if off <= CFG.onCourseMeters then
    local hdg = steerHeading(g.course, f)
    return string.format("On course. Track %s, %s. %s", fmtMag(g.course), turnPhrase(f, hdg), tail)
  end

  local side = g.xte > 0 and "right" or "left"
  local msg = string.format("We're %s %s of course", fmtDist(off, sys), side)
  local diverging = (g.xte > 0) == (g.xrate > 1)
  if diverging and math.abs(g.xrate) > 1 then msg = msg .. " and still drifting further off" end
  msg = msg .. ". "

  if off > CFG.directAboveMeters then
    local hdg = steerHeading(g.brgTrue, f)
    local bearingTxt = ""
    if math.abs(angDiff(g.brgTrue, hdg)) > 2 then bearingTxt = ", bearing " .. fmtMag(g.brgTrue) end
    return msg .. string.format("Too far off to intercept; recommend going direct: %s%s. %s",
                                turnPhrase(f, hdg), bearingTxt, tail)
  end

  local la = math.max(1500, f.gs * 60)
  local ang = math.min(CFG.maxIntercept, math.atan2(off, la) * DEG)
  local trackToFly = (g.course + (g.xte > 0 and -ang or ang)) % 360
  local hdg = steerHeading(trackToFly, f)
  local turnTxt = turnPhrase(f, hdg):gsub("^%l", string.upper)
  msg = msg .. turnTxt .. " to intercept"
  local rate = (g.xte > 0) and -g.xrate or g.xrate         -- m/s toward the line
  if rate > 1 then
    local t = fmtTime(off / rate)
    if t and off / rate < 1200 then msg = msg .. ", " .. t end
  end
  msg = msg .. string.format(". Then track %s. %s", fmtMag(g.course), tail)
  return msg
end

local function nextWaypointAdvice(st, f, g)
  local sys = st.units
  local wp = g.wp
  local parts = {}
  if st.direct then
    parts[#parts + 1] = "Flying direct."
  elseif st.route[st.nextIdx - 1] then
    parts[#parts + 1] = string.format("On leg %d to %d.", st.nextIdx - 1 - CFG.waypointNumberOffset,
                                      st.nextIdx - CFG.waypointNumberOffset)
  end
  parts[#parts + 1] = string.format("%s: bearing %s, %s%s.", wpLabel(st, st.nextIdx):gsub("^%l", string.upper),
                                    fmtMag(g.brgTrue), fmtDist(g.dist, sys),
                                    fmtTime(g.ete) and (", " .. fmtTime(g.ete)) or "")
  if wp.alt then parts[#parts + 1] = string.format("Planned altitude %s.", fmtAlt(wp.alt, sys)) end
  local after = st.route[st.nextIdx + 1]
  if after then
    parts[#parts + 1] = string.format("After that, course %s for %s to %s.",
      fmtMag(brg(wp, after)), fmtDist(dist(wp, after), sys), wpLabel(st, st.nextIdx + 1))
  else
    parts[#parts + 1] = "That's the last waypoint."
  end
  return table.concat(parts, " ")
end

------------------------------------------------------------------------------
-- Radio navigation
------------------------------------------------------------------------------
local function visible(f, b)
  local ok, v = pcall(land.isVisible, { x = f.x, y = f.alt, z = f.z }, { x = b.x, y = b.h + 10, z = b.z })
  if ok then return v end
  return true
end

local function stationsFor(f, kind, maxCount, scoreFn)
  local cand = {}
  for _, b in ipairs(NC.beacons) do
    if b.kinds[kind] then
      local d = dist(f, b)
      local maxd = RANGE_M[b.type] or RANGE_M[kind] or 60000
      if kind ~= "ADF" then
        local h1 = math.max(f.agl, 1)
        maxd = math.min(maxd, 4120 * (math.sqrt(h1) + math.sqrt(10)))
      end
      if d <= maxd then cand[#cand + 1] = { b = b, d = d, s = scoreFn and scoreFn(b, d) or d } end
    end
  end
  table.sort(cand, function(a, c) return a.s < c.s end)
  local out, checked = {}, 0
  for _, e in ipairs(cand) do
    checked = checked + 1
    if checked > 25 then break end
    if kind == "ADF" or visible(f, e.b) then
      out[#out + 1] = e
      if #out >= maxCount then break end
    end
  end
  return out
end

local function stationLabel(b)
  return b.ident .. (b.near and (", near " .. b.near) or "")
end

local function relPhrase(rel)
  if math.abs(rel) < 5 then return "dead ahead" end
  return string.format("%d degrees %s", math.floor(math.abs(rel) + 0.5), rel > 0 and "right" or "left")
end

local function stationLine(st, f, kind, e)
  local b, sys = e.b, st.units
  local toSta = brg(f, b)
  if kind == "ADF" then
    local rel = angDiff(toMag(f.hdg), toMag(toSta))
    return string.format("ADF: tune %d kHz, %s. Station bearing %s, %s, %s away.",
      math.floor(b.freq * 1000 + 0.5), stationLabel(b), fmtMag(toSta), relPhrase(rel), fmtDist(e.d, sys))
  elseif kind == "VOR" then
    return string.format("VOR: tune %.2f, %s. We're on the %s radial, about %s out.",
      b.freq, stationLabel(b), fmtMag(brg(b, f)), fmtDist(e.d, sys))
  elseif kind == "TACAN" then
    return string.format("TACAN: channel %d, %s. Bearing %s, %s away.",
      b.chan, stationLabel(b), fmtMag(toSta), fmtDist(e.d, sys))
  else
    return string.format("RSBN: channel %d, %s. Bearing %s, %s away.",
      b.chan, stationLabel(b), fmtMag(toSta), fmtDist(e.d, sys))
  end
end

local ORDER = { "VOR", "ADF", "TACAN", "RSBN" }

-- distance from point p to the segment a-c
local function segDist(p, a, c)
  local dx, dz = c.x - a.x, c.z - a.z
  local l2 = dx * dx + dz * dz
  local t = 0
  if l2 > 0 then t = clamp(((p.x - a.x) * dx + (p.z - a.z) * dz) / l2, 0, 1) end
  return dist(p, { x = a.x + t * dx, z = a.z + t * dz })
end

local function ucfirst(s) return (s:gsub("^%l", string.upper)) end

local function relFull(rel)
  if math.abs(rel) > 175 then return "dead astern" end
  return relPhrase(rel)
end

-- Old behaviour: nearest stations, no waypoint context.
local function nearbyLines(st, f)
  local lines = {}
  for _, kind in ipairs(ORDER) do
    if st.instruments[kind] then
      for _, e in ipairs(stationsFor(f, kind, 2)) do lines[#lines + 1] = stationLine(st, f, kind, e) end
    end
  end
  return lines
end

-- Closest station of this kind to the waypoint, ignoring reception from here.
local function stationNearWp(kind, wp)
  local best, bd
  for _, b in ipairs(NC.beacons) do
    if b.kinds[kind] then
      local d = dist(b, wp)
      if d <= CFG.radioUsefulMeters and (not bd or d < bd) then best, bd = b, d end
    end
  end
  return best
end

-- How to use one station to get to the active waypoint.
local function wpStationLine(st, f, g, kind, e)
  local b, sys = e.b, st.units
  local wp = g.wp
  local label = ucfirst(wpLabel(st, st.nextIdx))
  local course = g.course or g.brgTrue
  local toSta, staToWp, wpToSta = brg(f, b), brg(b, wp), brg(wp, b)
  local dWp = dist(b, wp)

  local head
  if kind == "ADF" then
    head = string.format("ADF: tune %d kHz, %s.", math.floor(b.freq * 1000 + 0.5), stationLabel(b))
  elseif kind == "VOR" then
    head = string.format("VOR: tune %.2f, %s.", b.freq, stationLabel(b))
  else
    head = string.format("%s: channel %d, %s.", kind, b.chan, stationLabel(b))
  end

  -- Station is at (or next to) the waypoint: just fly to it.
  if dWp <= CFG.radioHomeMeters then
    local hdg = steerHeading(toSta, f)
    local where = dWp < 1000 and (label .. " is at the station.")
      or string.format("%s is %s %s of the station.", label, fmtDist(dWp, sys), cardinal(staToWp))
    local how
    if kind == "ADF" then
      how = string.format("Home on the needle: %s. Station is %s, %s away.", turnPhrase(f, hdg),
        relPhrase(angDiff(toMag(f.hdg), toMag(toSta))), fmtDist(e.d, sys))
    elseif kind == "VOR" then
      how = string.format("Set the OBS to %s (TO) and center the needle: %s, %s away.",
        fmtMag(toSta), turnPhrase(f, hdg), fmtDist(e.d, sys))
    else
      how = string.format("Station bearing %s, %s away: %s.", fmtMag(toSta), fmtDist(e.d, sys), turnPhrase(f, hdg))
    end
    return head .. " " .. where .. " " .. how
  end

  -- Otherwise: what the instrument will show at the waypoint, and what it shows now.
  local fix, now
  if kind == "ADF" then
    local relWp = angDiff(toMag(course), toMag(wpToSta))
    local relNow = angDiff(toMag(f.hdg), toMag(toSta))
    fix = string.format("At %s the station bears %s; on course the needle will read %s.",
      label, fmtMag(wpToSta), relFull(relWp))
    now = string.format("Needle reads %s now, station %s away.", relFull(relNow), fmtDist(e.d, sys))
  elseif kind == "VOR" then
    local lineAng = math.abs(angDiff(course, staToWp))
    lineAng = math.min(lineAng, 180 - lineAng)
    if lineAng < 25 then
      -- radial is nearly parallel to our track: crossing it is a poor fix, so track it instead
      local cr = math.rad(course)
      local ahead = ((b.x - f.x) * math.cos(cr) + (b.z - f.z) * math.sin(cr)) > 0
      fix = string.format("The station lines up with our track. Set the OBS to %s (%s) and keep the needle centered; %s is %s from the station.",
        fmtMag(course), ahead and "TO" or "FROM", label, fmtDist(dWp, sys))
    else
      fix = string.format("%s is on the %s radial, %s from the station. Set the OBS to %s (FROM); the needle centers when we cross that radial at the waypoint.",
        label, fmtMag(staToWp), fmtDist(dWp, sys), fmtMag(staToWp))
    end
    now = string.format("We're on the %s radial now, %s out.", fmtMag(brg(b, f)), fmtDist(e.d, sys))
  else
    fix = string.format("At %s the station will bear %s, %s away.", label, fmtMag(wpToSta), fmtDist(dWp, sys))
    now = string.format("Now bearing %s, %s away.", fmtMag(toSta), fmtDist(e.d, sys))
  end
  return head .. " " .. fix .. " " .. now
end

local function radioAdvice(st, f)
  local any = false
  for _, kind in ipairs(ORDER) do if st.instruments[kind] then any = true end end
  if not any then
    return "We have no radio navigation equipment I can use in this aircraft. We'll navigate by map and clock."
  end

  -- No active waypoint: fall back to the plain "what's around us" list.
  if not (st.route and #st.route >= 2 and not st.finished and st.route[st.nextIdx]) then
    local lines = nearbyLines(st, f)
    if #lines == 0 then return "Nothing usable in range at this altitude. We'll stick to map and clock." end
    return "No active waypoint, so here's what's around us.\n" .. table.concat(lines, "\n")
  end

  local g = legGeometry(st, f)
  local label = wpLabel(st, st.nextIdx)
  local function score(b) return segDist(b, f, g.wp) + 0.5 * dist(b, g.wp) end

  local lines = {}
  for _, kind in ipairs(ORDER) do
    if st.instruments[kind] then
      local picked
      for _, e in ipairs(stationsFor(f, kind, 4, score)) do
        if segDist(e.b, f, g.wp) <= CFG.radioUsefulMeters or dist(e.b, g.wp) <= CFG.radioUsefulMeters then
          picked = e
          break
        end
      end
      if picked then
        lines[#lines + 1] = wpStationLine(st, f, g, kind, picked)
        NC.tuneWanted = NC.tuneWanted or {}
        NC.tuneWanted[kind] = (kind == "ADF") and math.floor(picked.b.freq * 1000 + 0.5) or picked.b.freq
      else
        local b = stationNearWp(kind, g.wp)
        if b then
          lines[#lines + 1] = string.format("%s: %s is near %s but we can't receive it from here yet. Ask again when closer.",
            kind, stationLabel(b), label)
        end
      end
    end
  end

  if #lines > 0 then return table.concat(lines, "\n") end

  local near = nearbyLines(st, f)
  if #near == 0 then return "Nothing usable in range at this altitude. We'll stick to map and clock." end
  return string.format("No station close to our route to %s. Nearest ones:\n", label) .. table.concat(near, "\n")
end

local function positionAdvice(st, f)
  local sys = st.units
  local parts = {}
  local best, bd
  for _, ab in ipairs(NC.airbases) do
    local d = dist(f, ab)
    if not bd or d < bd then best, bd = ab, d end
  end
  if best and bd < 100000 then
    if bd < 1500 then
      parts[#parts + 1] = string.format("We're at %s.", best.name)
    else
      parts[#parts + 1] = string.format("We're %s %s of %s.", fmtDist(bd, sys), cardinal(brg(best, f)), best.name)
    end
  end
  parts[#parts + 1] = string.format("Altitude %s, %s above ground.", fmtAlt(f.alt, sys), fmtAlt(math.max(f.agl, 0), sys))
  for _, kind in ipairs(ORDER) do
    if st.instruments[kind] then
      local e = stationsFor(f, kind, 1)[1]
      if e then
        parts[#parts + 1] = stationLine(st, f, kind, e)
        break
      end
    end
  end
  return table.concat(parts, " ")
end

------------------------------------------------------------------------------
-- Waypoint sequencing
------------------------------------------------------------------------------
local function advance(st, announce)
  st.direct = nil
  st.offCourse = false
  if st.nextIdx >= #st.route then
    if not st.finished then
      st.finished = true
      if announce then sayTo(st, "That was the last waypoint. Flight plan complete.") end
    end
    return false
  end
  local passed = wpLabel(st, st.nextIdx)
  st.nextIdx = st.nextIdx + 1
  if announce then
    local u = Unit.getByName(st.unitName)
    if u and u:isExist() then
      local f = flightData(u)
      local g = legGeometry(st, f)
      sayTo(st, string.format("Passing %s. Next: %s, course %s, %s.", passed,
        wpLabel(st, st.nextIdx), fmtMag(g.course or g.brgTrue), fmtDist(g.dist, st.units)))
    end
  end
  return true
end

------------------------------------------------------------------------------
-- F10 menu commands
------------------------------------------------------------------------------
local function withState(gid, needRoute, fn)
  local st = NC.statesByGroup[gid]
  if not st then return end
  local u = Unit.getByName(st.unitName)
  if not (u and u:isExist()) then return end
  if needRoute and (not st.route or #st.route < 2) then
    sayTo(st, "I can't find a flight plan for this group. I can still help with radio navigation.")
    return
  end
  if needRoute and st.finished then
    sayTo(st, "Flight plan complete. There are no more waypoints.")
    return
  end
  fn(st, u, flightData(u))
end

local function safe(fn)
  return function(arg)
    local ok, err = pcall(fn, arg)
    if not ok then
      log("ERROR " .. tostring(err))
      trigger.action.outText("NavCopilot error: " .. tostring(err), 10)
    end
  end
end

local function cmdCourse(gid)
  withState(gid, true, function(st, u, f) sayTo(st, courseAdvice(st, f, legGeometry(st, f))) end)
end
local function cmdNext(gid)
  withState(gid, true, function(st, u, f) sayTo(st, nextWaypointAdvice(st, f, legGeometry(st, f))) end)
end
-- Select the target waypoint, flying direct from where we are now.
local function cmdDirectTo(arg)
  withState(arg.gid, true, function(st, u, f)
    st.nextIdx, st.direct, st.finished, st.offCourse = arg.idx, { x = f.x, z = f.z }, false, false
    sayTo(st, courseAdvice(st, f, legGeometry(st, f), true))
  end)
end
-- Select a leg of the original route (previous waypoint -> this waypoint).
local function cmdResumeLeg(arg)
  withState(arg.gid, true, function(st, u, f)
    st.nextIdx, st.direct, st.finished, st.offCourse = arg.idx, nil, false, false
    local n = arg.idx - CFG.waypointNumberOffset
    sayTo(st, string.format("Resuming the route, leg %d to %d. ", n - 1, n) .. courseAdvice(st, f, legGeometry(st, f)))
  end)
end
local function cmdSkip(gid)
  withState(gid, true, function(st, u, f)
    if st.nextIdx >= #st.route then sayTo(st, "That already is the last waypoint."); return end
    advance(st, false)
    sayTo(st, "Skipping ahead. " .. nextWaypointAdvice(st, f, legGeometry(st, f)))
  end)
end
local function cmdPrev(gid)
  withState(gid, true, function(st, u, f)
    if st.nextIdx <= 2 then sayTo(st, "We're already on the first leg."); return end
    st.nextIdx = st.nextIdx - 1
    st.direct = nil
    sayTo(st, "Going back. " .. nextWaypointAdvice(st, f, legGeometry(st, f)))
  end)
end
local function cmdPos(gid)
  withState(gid, false, function(st, u, f) sayTo(st, positionAdvice(st, f)) end)
end
local function cmdRadio(gid)
  withState(gid, false, function(st, u, f) 
    sayTo(st, radioAdvice(st, f))
    local w = NC.tuneWanted or {}
    NC.pendingTune = string.format("%s|ADF=%s|VOR=%s", st.typeName, tostring(w.ADF), tostring(w.VOR))
    NC.tuneWanted = nil
  end)
end
local function cmdAuto(gid)
  withState(gid, false, function(st, u, f)
    st.auto = not st.auto
    sayTo(st, st.auto and "Roger, I'll call out course deviations and waypoints."
                       or "Roger, I'll stay quiet unless you ask.", 8)
  end)
end

local function cap(txt) return (txt:gsub("^%l", string.upper)) end

-- Fills `parent` with one command per entry of `indices`; more than 9 entries
-- continue in a nested "More..." submenu (DCS shows at most ~10 items per menu).
local function addPagedMenu(gid, parent, indices, labelFn, fn)
  local function fill(menu, from)
    local remaining = #indices - from + 1
    local n = remaining <= 9 and remaining or 8
    for k = from, from + n - 1 do
      missionCommands.addCommandForGroup(gid, labelFn(indices[k]), menu, safe(fn), { gid = gid, idx = indices[k] })
    end
    if remaining > 9 then
      fill(missionCommands.addSubMenuForGroup(gid, "More...", menu), from + n)
    end
  end
  fill(parent, 1)
end

local function buildMenu(st)
  local gid = st.groupId
  local size = st.route and #st.route or 0
  if NC.menus[gid] then
    if NC.menus[gid].size == size then return end          -- same route, keep the menu
    missionCommands.removeItemForGroup(gid, NC.menus[gid].path)
  end
  local root = missionCommands.addSubMenuForGroup(gid, "Navigator")
  NC.menus[gid] = { path = root, size = size }
  local function add(text, fn) missionCommands.addCommandForGroup(gid, text, root, safe(fn), gid) end
  add("Where are we?",             cmdPos)
  add("Back on course?",           cmdCourse)
  add("Next waypoint",             cmdNext)
  add("Radio navigation help",     cmdRadio)
  if size >= 2 then
    local idx = {}
    for i = 2, size do idx[#idx + 1] = i end
    addPagedMenu(gid, missionCommands.addSubMenuForGroup(gid, "Direct to waypoint", root), idx,
      function(i) return cap(wpLabel(st, i)) end, cmdDirectTo)
    addPagedMenu(gid, missionCommands.addSubMenuForGroup(gid, "Resume route on leg", root), idx,
      function(i)
        local n = i - CFG.waypointNumberOffset
        local nm = st.route[i].name
        return string.format("Leg %d to %d%s", n - 1, n, (nm and nm ~= "") and (" (" .. nm .. ")") or "")
      end, cmdResumeLeg)
    add("Skip waypoint",           cmdSkip)
    add("Previous waypoint",       cmdPrev)
  end
  add("Toggle auto callouts",      cmdAuto)
end

------------------------------------------------------------------------------
-- Player tracking
------------------------------------------------------------------------------
local function isAllowed(u, typeName)
  if CFG.excludeTypes[typeName] then return false end
  if CFG.includeTypes[typeName] then return true end
  if not CFG.helicoptersOnly then return true end
  local ok, desc = pcall(function() return u:getDesc() end)
  return ok and desc and desc.category == Unit.Category.HELICOPTER
end

NC._buildMenu = buildMenu

local function ensureState(u)
  local name = u:getName()
  if NC.statesByUnit[name] or NC.ignored[name] then return end
  local typeName = u:getTypeName()
  if not isAllowed(u, typeName) then NC.ignored[name] = true; return end
  local g = u:getGroup()
  if not g then return end
  local gid, gname = g:getID(), g:getName()

  local ac = CFG.aircraft[typeName] or CFG.defaultAircraft
  local inst = {}
  for k, v in pairs(ac.instruments or {}) do if v then inst[k] = true end end

  local st = {
    unitName = name, groupId = gid, groupName = gname, typeName = typeName,
    instruments = inst, units = CFG.units or ac.units or "imperial",
    route = NC.routeOverrides[gname] or loadRouteFromMission(gid),
    nextIdx = 2, auto = CFG.autoCallouts, lastCall = -1e9,
  }
  NC.statesByUnit[name] = st
  NC.statesByGroup[gid] = st
  buildMenu(st)
  log(string.format("tracking %s (%s) group %s, %d route points", name, typeName, gname, st.route and #st.route or 0))

  if CFG.announceReady then
    local hasPlan = st.route and #st.route >= 2
    sayTo(st, hasPlan
      and string.format("Ready. I have the flight plan, %d waypoints. F10 > Navigator when you need me.", #st.route - 1)
      or "Ready, but I can't find a flight plan for this group. Radio navigation help is still available under F10 > Navigator.", 12)
  end
end

local function scanPlayers()
  for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE, coalition.side.NEUTRAL }) do
    local ok, players = pcall(coalition.getPlayers, side)
    if ok and players then
      for _, u in ipairs(players) do
        if u and u:isExist() then ensureState(u) end
      end
    end
  end
end

local function updateState(st, u)
  if not st.route or #st.route < 2 or st.finished then return end
  if not u:inAir() then return end
  local f = flightData(u)
  local g = legGeometry(st, f)
  local radius = math.max(CFG.reachRadiusMeters, f.gs * 8)
  if g.dist < radius or (g.along and g.along > g.legLen and g.dist < radius * 3) then
    advance(st, st.auto)
    return
  end
  if not st.auto or not g.xte then return end
  local now = timer.getTime()
  local off = math.abs(g.xte)
  if off > CFG.autoXteMeters then
    if not st.offCourse or (now - st.lastCall) > CFG.autoRepeatSeconds then
      st.offCourse, st.lastCall = true, now
      sayTo(st, courseAdvice(st, f, g))
    end
  elseif st.offCourse and off < CFG.autoXteMeters * 0.5 then
    st.offCourse = false
    sayTo(st, string.format("Back on course. Track %s.", fmtMag(g.course)), 10)
  end
end

local function tick()
  if NC.stopped then return nil end
  local ok, err = pcall(function()
    if not NC.inited then initWorld() end
    scanPlayers()
    for name, st in pairs(NC.statesByUnit) do
      local u = Unit.getByName(name)
      if u and u:isExist() then
        updateState(st, u)
      else
        NC.statesByUnit[name] = nil
        if NC.statesByGroup[st.groupId] == st then NC.statesByGroup[st.groupId] = nil end
      end
    end
  end)
  if not ok then log("tick error: " .. tostring(err)) end
  return timer.getTime() + CFG.tickSeconds
end

NC.timerId = timer.scheduleFunction(tick, nil, timer.getTime() + 3)

function NC.stop()
  NC.stopped = true
  if NC.timerId then pcall(timer.removeFunction, NC.timerId) end
  for gid, m in pairs(NC.menus) do pcall(missionCommands.removeItemForGroup, gid, m.path) end
  log("stopped")
  NavCopilot = nil      -- a later enable reinjects a clean copy
end
log("v" .. NC.version .. " loaded")

-- exposed for testing / future integration
NC._t = { legGeometry = legGeometry, courseAdvice = courseAdvice, radioAdvice = radioAdvice,
          positionAdvice = positionAdvice, nextWaypointAdvice = nextWaypointAdvice,
          flightData = flightData, kindsFor = kindsFor, initWorld = initWorld, tick = tick }
