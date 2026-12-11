# NavCopilot

**A virtual navigator/copilot for DCS World.** Ask it through the F10 menu and it tells you, like a real copilot would, where you are, how far off the route you are and which heading brings you back. It can also suggest which NDB, VOR or TACAN to tune, using only the instruments your aircraft actually has.

Built with the **UH-1H Huey** in mind (no GPS, no moving map, a real-life copilot with a kneeboard and a map), but it works with any helicopter and can be enabled for fixed-wing aircraft too.

> **Status: alpha (v0.2).** Developed and tested against a mock DCS environment. Real in-game testing is the next step; see [Known limitations](#known-limitations) and [Troubleshooting](#troubleshooting).

---

## Features

- **Route following.** Reads your group's route from the mission and compares it with your live position: cross-track error, wind-corrected intercept heading, distance and ETE to the next waypoint.
- **Choose your target and leg.**
  - *Direct to waypoint*: redraws the leg from where you are now.
  - *Resume route on leg*: pick any leg of the original route (e.g. "Leg 1 to 2") and get intercept guidance back onto it.
  - Skip and previous waypoint.
- **Radio navigation help.** Suggests stations to tune and gives bearings or radials. It respects the aircraft's instruments (the Huey gets ADF and VOR, no TACAN or DME) and radio range (line of sight for VHF, ground wave for NDBs).
- **Position reports.** "We're 12 miles southwest of Rovaniemi, on the 215 radial of ROI."
- **Optional automatic callouts.** Off-course warnings and waypoint passing, toggled from the menu.
- **Copilot-style phrasing.** Magnetic headings, nautical miles and feet for Western aircraft, kilometers and meters for Russian ones.
- **Zero mission setup.** No triggers or scripts in the mission editor. A hook injects it into every mission; disable it globally or per mission with a file-name tag.

Example output:

> *We're 1.1 miles left of course. Turn right heading 061 to intercept. Then track 027. Waypoint 1 is 6.8 miles ahead, about 4 minutes.*

---

## Installation

1. Download the release zip (or clone this repository).
2. Copy the contents into your `Saved Games\DCS\` folder (merge folders):

```
Saved Games\DCS\
├── Scripts\
│   ├── Hooks\
│   │   └── NavCopilot-hook.lua
│   └── NavCopilot\
│       ├── copilot.lua
│       ├── config.lua
│       └── beacons\
│           ├── Kola.json
│           └── GermanyCW.json
```

3. Start a mission and open **F10 > Navigator**.

To uninstall, delete `Scripts\Hooks\NavCopilot-hook.lua`.

For DCS Open Beta, use the `Saved Games\DCS.openbeta\` folder instead.

---

## Usage

**F10 > Navigator**

| Command | What it does |
|---|---|
| Where are we? | Nearest airfield, altitude, plus a fix from a navaid the aircraft can use |
| Back on course? | Cross-track error, heading to intercept, time to intercept |
| Next waypoint | Bearing, distance, ETE, planned altitude, following leg |
| Radio navigation help | Which NDB/VOR/TACAN to tune, with bearing or radial and distance |
| Direct to waypoint > | Pick a waypoint; guidance is redrawn from your current position |
| Resume route on leg > | Pick a leg of the original route and intercept it |
| Skip waypoint / Previous waypoint | Step through the route |
| Toggle auto callouts | Off-course warnings and waypoint passing |

Long routes page automatically under "More...". Waypoint numbers follow the mission editor (the start point is waypoint 0). Passing a waypoint automatically moves you to the next planned leg.

---

## Configuration

Edit `Scripts\NavCopilot\config.lua`, then restart the mission (no need to restart DCS):

```lua
return {
  enabled = true,                       -- false = the loader does nothing
  skipMissionNames = { "%[NoNav%]" },   -- put [NoNav] in a .miz file name to skip it
  helicoptersOnly = true,               -- fixed-wing aircraft need includeTypes
  includeTypes = { ["A-10C_2"] = true },
  autoCallouts = false,
  units = "metric",                     -- force units (default: per aircraft)
  magVarOverride = 6,                   -- magnetic variation, degrees east positive
  aircraft = {
    ["UH-1H"] = { instruments = { ADF = true, VOR = true } },
  },
}
```

Instruments per aircraft type are defined in `copilot.lua` (`CFG.aircraft`) and can be overridden from `config.lua`. Supported instrument kinds: `ADF`, `VOR`, `TACAN`, `RSBN`.

---

## How it works

```
 DCS starts mission
        │
        ▼
 Hooks\NavCopilot-hook.lua          (hook environment: has file access)
   • reads config.lua, beacons\<Theatre>.json, copilot.lua
   • injects them into the mission scripting environment
        │
        ▼
 copilot.lua                         (mission scripting environment)
   • finds player helicopters, adds the F10 menu
   • route    ← env.mission (the route authored in the mission editor)
   • position ← unit:getPoint() / getVelocity() every few seconds
   • navaids  ← beacons JSON, converted with coord.LLtoLO
   • computes cross-track error, intercept heading, ETE, radials, bearings
   • output   → trigger.action.outTextForGroup (text; TTS hook available)
```

Key points:

- **Route source.** DCS does not let scripts read a group's route back from the running simulation, so the route comes from the mission file's data (`env.mission`). Position data is live.
- **Heading conventions.** Internally everything is true bearing; everything spoken is magnetic, using a per-theatre variation table (approximate, overridable).
- **Wind.** The aircraft's ground track (from its velocity vector) is compared with its heading to estimate drift and correct the suggested heading.
- **Navaid range.** VHF stations (VOR, TACAN, RSBN) must be inside the 4/3-earth radio horizon from your height above ground and pass a `land.isVisible` line-of-sight check. NDBs ignore line of sight.

---

## Beacon data format

`beacons\<Theatre>.json` is an array of objects. The file name must match the theatre name used by DCS (`Kola`, `GermanyCW`, `Caucasus`, `Syria`, ...).

```json
{
  "name": "ROVANIEMI",
  "callsign": "ROI",
  "type": "VOR_DME",
  "frequency_mhz": 117.7,
  "channel": 124,
  "lat": 66.562533,
  "lon": 25.820399
}
```

| Beacon `type` | Used as |
|---|---|
| `VOR`, `VOR_DME` | VOR |
| `VORTAC` | VOR and TACAN |
| `TACAN`, `AIRPORT_TACAN` | TACAN |
| `HOMER`, `AIRPORT_HOMER`, `ILS_NEAR_HOMER`, `ILS_FAR_HOMER` | ADF (NDB); `frequency_mhz` is in MHz (0.38 = 380 kHz) |
| `RSBN` | RSBN |

ILS localizers, glideslopes, PRMG and standalone DME entries are currently ignored.

**Data quality note.** In the sample files the `name` column is shifted relative to the other fields. NavCopilot therefore ignores `name` and labels stations as `<callsign>, near <nearest airfield>`. Fix the extractor pairing before relying on `name`.

---

## Integration

Other scripts (for example a mission or battle manager that generates routes at runtime) can give NavCopilot a route, since dynamic routes are not visible in the mission file:

```lua
NavCopilot.setRoute("Hueys-1", {
  { x = 12000, z = 34000, alt = 300, name = "Start" },   -- DCS coordinates: x = north, z = east (metres)
  { x = 20000, z = 41000, alt = 450, name = "RV" },
})
```

Text-to-speech can be attached without touching the core:

```lua
NavCopilot.addSpeechHandler(function(state, text)
  -- send `text` to SRS, an external app, etc.
end)
```

---

## Known limitations

- The route is the one authored in the mission editor. Routes changed at runtime, cockpit-edited steerpoints and dynamically spawned groups are not visible unless supplied through `NavCopilot.setRoute`.
- Only the first player unit of a group drives the menu; no multi-crew handling yet.
- Magnetic variation is a per-theatre constant and does not change with the mission date.
- Text only for now.
- Tested only against a mock DCS API so far. Behaviors such as `net.dostring_in`, `a_do_script`, nested F10 menus and `coord.LLtoLO` still need confirmation in the game.

## Roadmap

- [ ] In-game testing and fixes
- [ ] TTS (SRS / external speech engine)
- [ ] Cross-bearing fixes using two stations
- [ ] Multi-crew and multiplayer handling
- [ ] Date-aware magnetic variation
- [ ] ILS/localizer awareness and standalone DME
- [ ] Beacon extractor fixes and automatic updates per map
- [ ] Route recording as a fallback when no editor route exists

## Troubleshooting

Check `Saved Games\DCS\Logs\dcs.log` for lines containing `NavCopilot`:

| Log line | Meaning |
|---|---|
| `hook installed` | The hook loaded when DCS started |
| `injected (theatre=..., N beacons)` | The module and beacons were injected at mission load |
| `tracking <unit> (<type>) ... N route points` | A player aircraft was detected and its route found |
| `no beacon file for theatre ...` | Add `beacons\<Theatre>.json`; radio navigation help is disabled meanwhile |

No Navigator menu? Check that the aircraft is a helicopter (or listed in `includeTypes`), that the mission file name does not contain the skip tag, and that `enabled` is not `false` in `config.lua`.

## License

To be decided.
