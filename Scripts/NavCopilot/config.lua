-- NavCopilot configuration. Everything here is optional; delete a line to get the default.
-- Edit, then restart the mission (no need to restart DCS).
return {
  enabled = true,                 -- false = loader does nothing at all

  -- Lua patterns; if the mission file name matches one, NavCopilot is not loaded.
  -- Example: put "[NoNav]" in a mission's file name to skip it (brackets escaped below).
  skipMissionNames = { "%[NoNav%]" },

  helicoptersOnly = true,         -- F10 menu only for helicopters...
  includeTypes = {                -- ...plus these fixed-wing types
    -- ["A-10C_2"] = true,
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
