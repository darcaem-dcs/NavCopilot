-- NavCopilot configuration. Everything here is optional; delete a line to get the default.
-- Edit, then restart the mission (no need to restart DCS).
return {
  enabled = true,                 -- false = hook does nothing at all (no hotkey, no window)

  -- ON/OFF switch you control in game. The choice is remembered in state.lua.
  defaultEnabled = false,         -- used only until you toggle it for the first time
  hotkey = "Ctrl+Shift+N",        -- opens the popup (or toggles directly, see below)
  windowStartsVisible = false,    -- show the popup from mission start?
  hideMethod = "offscreen",       -- how the popup is hidden while keeping the hotkey alive: "offscreen", "tiny" or "hide"
  hotkeyMode = "window",          -- "window" = hotkey shows/hides the popup; "toggle" = hotkey flips ON/OFF directly

  -- Lua patterns; if the mission file name matches one, NavCopilot is not loaded at mission start.
  -- (Toggling it on by hand still works.)
  skipMissionNames = { "%[NoNav%]" },

  -- Theatre name -> beacons\<name>.lua, if it isn't found automatically.
  -- beaconFiles = { TheChannel = "Channel" },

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