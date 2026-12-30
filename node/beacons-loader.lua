
-- Appended after the beacon files: fills NavCopilot.beaconsRaw for this theatre (same rules as the hook)
local theatre = env.mission.theatre
local alias = { GermanyCW = "GermanyColdWar", SinaiMap = "Sinai", MarianaIslandsWWII = "MarianasWWII" }
local useful = { VOR = true, VOR_DME = true, VORDME = true, VORTAC = true, TACAN = true, AIRPORT_TACAN = true,
  HOMER = true, AIRPORT_HOMER = true, AIRPORT_HOMER_WITH_MARKER = true, ILS_NEAR_HOMER = true, ILS_FAR_HOMER = true, RSBN = true }
NavCopilot = NavCopilot or {}
local file = files[theatre] or files[alias[theatre] or ""]
if not file then env.info("NavCopilot: no beacon file for " .. tostring(theatre)) return end
local box = setmetatable({
  dofile = function() end,
  require = function() return { translate = function(s) return s end } end,
}, { __index = function(_, k)
  if type(k) == "string" and k:sub(1, 12) == "BEACON_TYPE_" then return k:sub(13) end
end })
setfenv(file, box)
local ok, err = pcall(file)
if not ok then env.info("NavCopilot: beacon file error: " .. tostring(err)) return end
local list = {}
for _, r in ipairs(box.beacons or {}) do
  local t = tostring(r.type)
  if t == "VORDME" then t = "VOR_DME" end
  local p = r.position
  if useful[t] and p then
    local cs = r.callsign
    if cs == nil or cs == "" then cs = r.display_name or "" end
    list[#list + 1] = { type = t, callsign = tostring(cs), name = tostring(r.display_name or ""),
      frequency_mhz = tonumber(r.frequency) and tonumber(r.frequency) / 1e6, channel = r.channel, x = p[1], h = p[2], z = p[3] }
  end
end
NavCopilot.beaconsRaw = list
