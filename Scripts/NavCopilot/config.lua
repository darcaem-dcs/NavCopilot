-- NavCopilot configuration. Everything here is optional; delete a line to get the default.
-- Edit, then restart the mission (no need to restart DCS).
return {
  enabled = true,                -- MASTER SWITCH: set to true to load NavCopilot in every mission

  -- Lua patterns; if the mission file name matches one, NavCopilot is not loaded
  -- even when enabled = true (e.g. name a mission "[NoNav] My mission.miz").
  skipMissionNames = { "%[NoNav%]" },

  -- Theatre name -> beacons\<name>.lua, if it isn't found automatically.
  -- beaconFiles = { TheChannel = "Channel" },

  helicoptersOnly = true,         -- F10 menu only for helicopters...
  includeTypes = {                -- ...plus these fixed-wing types
     ["C-101EB"] = true,
	 ["C-101CC"] = true
  },
  excludeTypes = {
    -- ["Ka-50"] = true,
  },

  autoCallouts = false,           -- start with automatic callouts on? (toggle in F10 anyway)
  messageSeconds = 20,

  -- units = "metric",            -- force metric or imperial for every aircraft
  -- magVarOverride = 6,          -- degrees, east positive (otherwise per-theatre table)

  -- Instruments per aircraft type (merged with the built-in table).
  -- aircraft = {
  --   ["UH-1H"] = { instruments = { ADF = true, VOR = true } },
  --   ["SA342M"] = { instruments = { ADF = true }, units = "metric" },
  -- },
}