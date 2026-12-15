# 08 — MCP Quickstart (Husky Harbor Test Pad)

Part of the [Husky docs](README.md). A repeatable recipe for driving a live engine instance through the MCP bridge to build the first test pad in `worlds/husky_harbor.world`.

- Engine protocol reference: [`docs/mcp.md`](../docs/mcp.md)
- Node MCP server (Cursor / Claude / …): `tools/mcp/spartan_engine/server.mjs` (`npm install` done once in that folder)
- PowerShell helper for raw TCP: [`tools/husky/spartan-mcp.ps1`](../tools/husky/spartan-mcp.ps1)

---

## 1. Start and connect

```powershell
# From the repo root. Add -Visible to watch the editor, -World to open a world at boot.
. .\tools\husky\spartan-mcp.ps1
$p = Start-HuskyEngine -Port 47777              # hidden: --mcp-control --mcp-port=47777 --mcp-hidden --no-steam
$c = Connect-HuskyBridge -Port 47777
Send-HuskyCommand "ping request_id=1"
```

Rules: one driver per instance; only stop an instance you started; mutations require edit mode; never hand-edit `.world` files. Hidden instances log to `binaries/logs/log_headless.txt`.

With an MCP client instead of raw TCP: register `tools/mcp/spartan_engine/server.mjs` (see `docs/mcp.md`) and use the tool families (`world_*`, `entity_*`, `terrain_*`, `spline_*`, `screenshot_*`, `camera_set_view`, `execute_lua`, …).

## 2. The pass (what was executed for the first time on 2026-12-15)

| Step | Command(s) | Result |
|---|---|---|
| Look first | `world_load path=<encoded D:/Game Dev/husky/worlds/husky_harbor.world>`, `Wait-HuskyWorldLoaded`, `terrain_get`, `camera_set_view position=-300,180,-360 look_at=0,0,0`, `screenshot_take path=cache/mcp/thumbnails/husky_before.png` | 1022 m flat terrain, 512² @ 2 m, 16 tiles |
| Make it husky | `world_set_environment description="Husky Harbor — arcade valley test pad (Phase 1)" time_of_day=0.30 wind=6,0,-2 rain=0` | description fixed, morning light, breeze |
| Shape the ground | `terrain_sculpt mode=raise tip=round radius=130 amount=0.1 falloff=0.9 points=0,-70,-45,-55,45,-55,-20,-95,25,-95,0,-45,-55,-75,55,-75 repeat=12` then a second pass `radius=100 amount=0.1 falloff=1 points=0,-80,-25,-70,25,-70 repeat=10` | gentle hill, crest ≈ 10.4 m at (0, −70) |
| Sample heights | `terrain_surface_sample points=0,70,-40,35,-70,-15,-45,-65,10,-85,65,-55,70,5,40,55,0,-70` | heights for the trail control points |
| Lay the trail | `spline_create_road name=trail_harbor_loop points=<8 xyz at sampled heights> road_width=3.0 conform_to_terrain=false closed_loop=true mesh_enabled=false` | closed spline `trail_harbor_loop`, **460.03 m**, 8 points, no road mesh |
| Mark points | `entity_create_primitive` ×4: `marker_kennel_pad` (cube 8×0.25×8 at 0,0.6,70), `marker_hill_beacon` (cylinder at 10,12,-85), `marker_pickup_point` (sphere at 70,2.6,5), `marker_dropoff_point` (sphere at -70,4.2,-15) | 4 marker entities (default material) |
| Script + HUD | companion script draws "Husky Harbor - test pad" + elapsed seconds in `Tick` | loaded on world load, started/stopped with play mode |
| Save | `world_save` | `worlds/husky_harbor.world`, `terrain_sculpt.bin`, `materials/terrain_2.xml` |
| Verify from disk | `world_load` same path → wait → `engine_set_mode mode=play` → wait 4 s → `screenshot_take path=cache/mcp/thumbnails/husky_harbor_play.png` → `engine_set_mode mode=edit` | log: `companion script started` / `stopped (8.1 s of play)`, 60 fps, screenshot OK |
| Stop | `Stop-HuskyEngine -Process $p` | — |

## 3. Gotchas learned

- **`terrain_sculpt` args:** `points` is a flat `x,z` list; `amount` is the displacement per dab (≈ metres at full falloff), `repeat` (1–256) multiplies dabs, `radius`/`falloff` shape the footprint. Many arranged dabs give a smooth hill; a single huge radius at the edge barely fades.
- **Terrain material gets renamed:** sculpting regenerates the terrain material as `materials/terrain_2.xml`; on save, the now-unreferenced `materials/terrain.xml` is pruned and the world's `OwnedResources` list is rewritten. Trust the engine's cleanup.
- **Screenshots** are normalized under `binaries/cache/mcp/blockout/thumbnails/` regardless of the `path=` given; `screenshot_take` is async (wait a few seconds). `screenshot` captures the scene, not the HUD.
- **Play mode resets the camera** to the physics-body camera start (ground level); edit-mode `camera_set_view` is not a player camera yet.
- **World description** can be set through `world_set_environment description=...`.
- Environment latitude/longitude/temperature amplitudes were only editable in the editor's **World Environment panel** at first; pass 2 added Lua + MCP hooks (below).
- `terrain_sculpt.bin` and the regenerated material are tracked (they live in `husky_harbor_resources/`); `generated_cache/` is ignored.

## 4. State of `husky_harbor` after pass 1

- Terrain: 1022 m tile grid, one gentle hill (crest ≈ 10.4 m) north of centre, flat harbour pad south.
- Trail: `trail_harbor_loop` closed spline, ≈ 460 m, 3 m wide, route-only (no mesh).
- Markers: kennel pad, hill beacon, pickup point, drop-off point.
- Companion script: minimal HUD in play mode.
- Ground palette still dark tundra (no snow look yet).

## 5. Pass 2: Arctic environment and weather presets (2026-12-15)

Goal: make the test pad genuinely Arctic and give it the 3-state weather layer the snow brick will later read.

| Step | How | Result |
|---|---|---|
| Engine hooks | `source/scripting/ScriptingWorld.cpp`: `World.SetLocation(lat, lon, elevation)`, `World.SetClimate(annual, seasonal, daily)`, `World.SetTimeScale(scale)`; `source/mcp/McpCommands.cpp`: `world_set_environment` accepts `latitude`, `longitude`, `elevation`, `time_scale`, `annual_temperature`, `seasonal_amplitude`, `daily_amplitude`, `cloud_coverage` (logged in [07 §7](07-code-architecture.md)) | incremental dev rebuild (~1 min) |
| Free the sun | `entity_remove_component id=light_directional type=script` (drops starter `sun.lua`, which pinned `LightPreset.day` + `DayNightCycle=false`), then `execute_lua` `l:SetFlag(LightFlags.DayNightCycle, true)` | world clock drives sun; saved `light flags="11"` |
| Exact Arctic values | `world_set_environment latitude=68.5 longitude=14.3 elevation=0 annual_temperature=-8 seasonal_amplitude=6 daily_amplitude=3 time_scale=200 cloud_coverage=0.30 wind=4,0,-1.5 rain=0` | — |
| Winter date | `execute_lua`: `World.SetDateUtc(2026, 12, 15, 11, 15, 0)` | `utc_days=9844.96875` (11:15 UTC ≈ 12:13 local solar): polar twilight glow, air ≈ −11 °C |
| Baseline wind | `world_set_environment wind=3,0,-1` | clear & cold default |
| Weather layer | companion script `ApplyPreset(name)` for `clear` / `light_snow` / `blizzard`; keys `1`–`3` in play; HUD shows preset + air temperature | see table |
| Save + verify | `world_save`, reload from disk, play → `input_inject keys=Alpha2 duration=0.15` + `input_inject release=true`, same for `Alpha3` → screenshots `husky_preset_clear.png`, `husky_preset_lightsnow.png`, `husky_preset_blizzard.png`, plus edit-mode view `husky_winter_twilight.png` | log lines confirm each preset; sky brightness drops 235 → 225 → 216; CPU smoke test still passes |

**Presets (companion script)**

| Preset | Key | Clouds | Wind (x, z) → speed | Rain (stand-in) | HUD label |
|---|---|---|---|---|---|
| `clear` | 1 | 0.30 | (3, −1) → 3.2 m/s | 0.00 | Clear & cold |
| `light_snow` | 2 | 0.80 | (5, −2) → 5.4 m/s | 0.15 | Light snow |
| `blizzard` | 3 | 1.00 | (14, −6) → 15.2 m/s | 0.50 | Blizzard |

`rain` is the engine's precipitation channel for now — a stand-in until snow particles and the snow brick own real snowfall. The preset table is the intended seam: wind → drift, clouds/temperature → snowfall/melt.

**Gotchas from pass 2**

- **Default date is June, not December.** `EnvironmentSettings::utc_days` defaults to 2026-06-18 (days since J2000 noon 9665.25). At 68.5 °N that's polar day (midnight sun): every `time_of_day` looks bright. Always set the date too: `World.SetDateUtc(2026, 12, 15, 11, 15, 0)` in Lua (or `Environment::SetDate` in C++).
- **68.5 °N on 15 December = no sunrise.** Local noon is a civil-twilight orange glow (`husky_winter_twilight.png`); nights are deep. For a visible low sun, pick a February/March date or a lower latitude.
- **The sun only follows the clock if `LightFlags.DayNightCycle` is set** on the directional light and no `sun.lua` script overrides it at load.
- **Lua names:** `World.SetPuddliness` / `World.GetPuddliness` (not `SetPuddles`); errors inside companion callbacks are logged and abort that callback only.
- **Key injection:** `input_inject keys=Alpha2 duration=0.15` then `input_inject release=true`; nothing reaches the OS.
- **Play-mode camera** is still the starter physics-body camera at ground level, so play screenshots are horizon-level; use edit mode `camera_set_view` for overview shots.

**State after pass 2**

- Environment: lat 68.5 °N, lon 14.3 °E, 2026-12-15 11:15 UTC, annual −8 °C, swings 6 / 3 °C, clouds 0.30, wind (3, 0, −1), rain 0, clock 200×; sun follows the world clock.
- Companion script: weather presets + HUD (preset label, air temperature, elapsed).
- World saved; `terrain_sculpt.bin` and `materials/terrain_2.xml` owned.
- Ground still reads as dark tundra — snow look (particles, terrain snow) is the next visual step.

## 6. Pass 3: Snow channel and snowfall emitter (2026-12-15)

Goal: stop pretending rain is snow. Keep `rain` untouched and add a sibling `snow` channel, then make the pad visibly snow.

**Engine: snow channel (sibling of rain, not a replacement)**

| Layer | What was added |
|---|---|
| `EnvironmentSettings` | `snow` 0..1 (clamped, default 0), saved as `<Environment … snow="…">`; old/upstream worlds load as 0 |
| Cloud coupling | effective clouds = max(clouds, 0.72 + 0.26 × snow) when snow > 0 — the same overcast rule rain uses |
| API | Lua `World.SetSnow(v)` / `World.GetSnow()`; MCP `world_set_environment snow=…`; editor Weather section **Snow** slider |
| Untouched | `rain` and everything it drives (wetness, puddles, car drops/dirt/lens) — snow has no wetness side effects |

**World: `snowfall_emitter`**

- New empty entity `snowfall_emitter` + `ParticleSystem`, then `component_set id=snowfall_emitter type=particle_system property=preset value=6` (enum index for `Snow`; the name string is rejected) → saved `preset="6"`, 20 000 max particles, 2 000 base rate, 8 s life, 10 m radius.
- Companion script presets now drive `World.SetSnow` (rain pinned to 0):

| Preset | Key | Clouds | Wind | Snow | Emitter rate | Wind influence |
|---|---|---|---|---|---|---|
| clear | 1 | 0.30 | (3, −1) | 0.00 | 0 | 0.4 |
| light_snow | 2 | 0.70 | (5, −2) | 0.35 | 840 | 0.96 |
| blizzard | 3 | 1.00 | (14, −6) | 1.00 | 2400 | 2.0 |

- In play the emitter follows the active camera at +8 m; in edit mode it stays at its saved spot (95, 45, 85), 7 m above the overview camera.

**Verified:** reload → play → `input_inject` Alpha2 / Alpha3 → log shows snow `0.00 → 0.35 → 1.00`; snowfall visible in `husky_snow_emitter.png` (edit overview: twilight + flakes) and the play shots `husky_snow_lightsnow.png`, `husky_snow_blizzard.png`; no Lua errors.

**Notes**

- Play-mode camera is still the starter ground-level body camera, so play shots are horizon-level with fewer flakes; the edit overview shows the snowfall best until the sled camera exists.
- Blizzard whiteout (fog/visibility) and ground snow cover are not wired yet — the channel is ready for them and for the snow brick.

## 7. Pass 4: Ground snow and blizzard mist (2026-12-15)

Goal: make the ground read as snow and let the blizzard close the horizon.

**Finding: the terrain snow layer already existed — gated by a snow line.**

- The terrain has 8 rule-driven layers including **snow** (index 5, flag 4, textures already in `binaries/project/materials/snow`), with `snow_amount` at 1.0. Its weight is `saturate((height − snow_line) / 130) × slope/wind/…` and the snow line (`level_snow`) defaulted to **400 m** — our 0–13 m test pad could never get snow.
- Engine hook: `terrain_layers_set level_snow=<metres>` (new arg → `Terrain::SetSnowLevel`, reported back by `terrain_layers_get`).
- `terrain_layers_set level_snow=-300 snow_amount=2.5` → snow layer dominates the ground (pale violet-white under polar twilight). `snow_amount=1` only blends lightly; `4` is full white; `2.5` keeps some terrain variation.

**Finding: the engine's mist controls give the blizzard its whiteout.**

- `r.atmosphere.mist_density`, `r.atmosphere.mist_height`, `r.atmosphere.ground_mist` (cvars; set from Lua with `Console.Set(name, "value")`).
- Presets now in the companion script:

| Preset | Key | Clouds | Wind | Snow | Emitter rate | Mist density / height / ground |
|---|---|---|---|---|---|---|
| clear | 1 | 0.30 | (3, −1) | 0.00 | 0 | 0.80 / 300 / 1.0 |
| light_snow | 2 | 0.70 | (5, −2) | 0.35 | 840 | 1.60 / 180 / 1.2 |
| blizzard | 3 | 1.00 | (14, −6) | 1.00 | 2400 | 6.00 / 40 / 2.0 |

- Blizzard look test in the edit overview (`husky_blizzard_look.png`): heavy cloud deck, horizon swallowed by orange haze, snow falling. Clear twilight baseline: `husky_harbor_clear.png`.

**Verified:** clear baseline applied and saved (`level_snow="-300"`, `snow_amount="2.5"`, `<Environment … snow="0" cloud_coverage="0.3">`, mist cvars 0.80 / 300 / 1.0 in `ConsoleVariables`); reload from disk → play → inject Alpha2 / Alpha3 → log shows `light_snow` then `blizzard`, no Lua errors; screenshots `husky_harbor_clear.png`, `husky_play_lightsnow.png`, `husky_play_blizzard.png`.

**Notes**

- Ground snow is still a binary terrain layer (not yet fed by the `snow` channel / snow brick) — later the brick will drive snow amount/height per cell.
- Play camera is still ground-level; mist reads best in the edit overview.

**Follow-up fix — snow stopping on play / vanishing after stop (2026-12-15)**

- *Playtest stopped the flakes* because `Start()` applied the default `clear` preset (snow 0 → emitter rate 0). Play now starts in `light_snow`; key `1` = clear (flakes stop), `2` = light snow, `3` = blizzard.
- *Flakes vanished after stopping play* because the engine's `PlaySession::StopFast()` restores poses, terrain and the Environment, but **not component properties or console cvars** — the emitter stayed at rate 0 and mist stayed at the last preset's values. The companion script now snapshots the edit-mode baseline in `Start()` (`fx:GetEmissionRate()`, `fx:GetWindInfluence()`, `Console.Get("r.atmosphere.mist_*")`) and restores it in `Stop()`.
- Verified via MCP: play → `light_snow` applied → keys 1/3 switch → stop → `emission_rate` back to `2000`, mist `0.80 / 300 / 1.0`, edit overview shows falling snow again (`husky_after_play.png`, `husky_fix_play_lightsnow.png`).

## 8. Pass 5: Sled handling spike (2026-12-15)

Goal: a driveable grey-box sled on `trail_harbor_loop` with two tunings to compare (Arcade vs Sim) — the Phase 1 go/no-go test.

**Engine hook** (logged in [07 §7](07-code-architecture.md)): `source/scripting/ScriptingComponentsPhysics.cpp` gains Lua `PhysicsForce` + `Physics:ApplyForce(force, mode)`, `GetAngularVelocity`, `SetRotationLock(x, y, z)`, `SetPositionLock(x, y, z)`. `ApplyForce` also wakes a resting PhysX body — the script sends a zero impulse every tick, because `SetLinearVelocity` alone does not wake a sleeping body (a resting sled froze until it was woken).

**Script module `husky_sled.lua`** (play-spawned, `dofile`d by the companion script):
- `sled_runtime`: 0.8 × 0.35 × 2.2 m box, 120 kg, `BodyType.Box`, friction 0.05, rotation locked to yaw (`SetRotationLock(true, false, true)`).
- Per-frame force model: dog pull toward target speed (taper `1 − s/vmax`), claw-brake decel, rolling drag, slope gravity along the trail (sample ahead/behind) plus cross-slope gravity across it (sample left/right) via 4 raycasts, runner grip `exp(−grip·dt)` damping lateral slide, yaw rate `steer·turn_rate·speedFactor·highSpeed`; horizontal velocity written back, vertical left to PhysX.
- 4 placeholder dogs (`dog_placeholder_1..4`) at gangline offsets (2.6 / 4.4 m ahead, ±0.55 m) with trot bob; chase camera `sled_camera_runtime` via `World.SetActiveCamera` (released on stop).
- Fare stub: reach `marker_pickup_point` → 90 s timer → reach `marker_dropoff_point` → tip = time left; HUD shows speed, tuning and fare status.
- Controls (both layouts active, remap in `KEYS`): urge `W`/`Z`, brake `S`, left `A`/`Q`, right `D`, tuning `T`. Weather keys `1–3` unchanged.

**Handling tunings**

| | pull / urge (m/s²) | vmax / urged (m/s) | brake (m/s²) | lateral grip (1/s) | turn rate (°/s) | slope / devers |
|---|---|---|---|---|---|---|
| Arcade | 3.2 / 5.6 | 6.2 / 8.3 | 6.5 | 9.0 | 95 | 0.55 / 0.25 |
| Sim | 2.2 / 4.0 | 5.6 / 7.2 | 3.2 | 1.6 | 62 | 1.0 / 1.0 |

**World edits:** `marker_kennel_pad` flattened (`position 0,0.28,70`, `scale 8,0.06,8`) so the sled no longer catches the slab edge; clock set to `time_scale=1` (200× ran from twilight into polar night within one playtest); sled spawn moved off the pad to (-8, 62), heading along the loop.

**Verified via MCP** (hidden instance, `input_inject`, sampling `entity_find`):
- `Z` held 6 s: steady acceleration from rest along heading ≈ −130°, pitch/roll stay 0.0 (yaw lock works).
- `S`: stops within ~1 s and holds; after resting, `Z` accelerates again (wake works).
- `D` while moving: yaw −127° → −31° (right); after `T` (sim) `Q`: −31° → −83° (left); log shows `Husky Sled: ready (tuning: arcade)` and `tuning -> sim`.
- `engine_set_mode edit`: clean stop, play-spawned entities removed, edit look restored (`sled_run_1.png`, `sled_run_2.png`).

**Known for the playtest:** snow state does not affect physics yet; sled cannot tip/jackknife; dogs/sled are plain boxes; dogs trot automatically (baseline pull), `Z`/`W` urges and `S` brakes.

**Follow-up after first playtest — speed feel + unblocking (2026-12-15)**

Feedback: "no speed feeling; sometimes the sled seems blocked".

- *Blocked:* the markers had been created with default physics colliders (the pickup / drop-off spheres sat right on the targets) → their Physics components were removed with `entity_remove_component id=marker_* type=physics` (pure visual triggers now). Steering got a low-speed floor (`0.35 + 0.65·min(|s|/1.8, 1)`) so the dogs can pivot the sled when nearly stopped; `S` brakes, then reverses once stopped (`vmax_reverse` 1.8 arcade / 1.2 sim m/s); `R` resets to the trail start; leaving the map bounds (`|x|` or `|z|` > 480 m, `y` < −25) auto-resets.
- *Speed:* PhysX contact friction was draining ~2.5 m/s² (box friction 0.05 combined with the terrain material by averaging). Added `Physics::SetFrictionCombineMin(bool)` (sets the body material's `frictionCombineMode` to `eMIN`; Lua `Physics:SetFrictionCombineMin`), set the sled's friction and rolling friction to 0 → the Lua model owns all drag. Retuned: Arcade pull 3.4 / urge 7.0, targets 5.0 / 8.6 m/s, brake 7.5, roll 0.15; Sim pull 1.8 / urge 5.2, targets 4.6 / 7.6, brake 3.0, roll 0.10.
- *Speed-feel cues:* chase camera closer and lower (5.6 m back, 2.25 m up), eases back 0.5 m at speed and widens horizontal FOV up to +16° with speed (`Camera:SetFovHorizontalDeg`); 12 render-only `trail_pole_01..12` entities created along the loop (`entity_create_primitive ... with_physics=false`) as parallax reference points.
- Verified via MCP telemetry: urged speed now 16.5 → 24.6 km/h on the hill climb (was ~12.5 km/h); `R` returned the sled from (-42, 35) to (-9.7, 0.8, 60.6); no Lua errors; `sled_fixed_speed.png` shows the closer camera + trail pole.

**Controls pass — pace ladder, no reverse, snow-hook standing (2026-12-15)**

Reference and design: [09 — Mushing reference & controls design](09-mushing-and-controls.md). The sled prototype now follows it:

- **Z is a call, not a throttle (pace ladder 0–3):** each press of `Z`/`W` raises the commanded pace one level — `1` Trot, `2` Fast trot, `3` Lope (max). The sled stands at the start line until the first *Hike!*; per-level `vmax`/`pull` live in the `TUNINGS` table (Arcade trot 4.6 / fast 6.8 / lope 9.2 m/s; Sim 4.2 / 6.0 / 8.0). Log callouts: `Hike! - hook up, pace: Trot 1/3`, `Hike! Hike! - pace: Fast trot 2/3`, `Hike! Hike! Hike! - pace: Lope 3/3`.
- **Two separate slowing tools (second pass):**
  - `S` = voice orders down: each press lowers the commanded pace one level — `Easy! - pace: Fast trot 2/3`, `Easy! - pace: Trot 1/3`, `Whoa! - pace: Stand`. At Stand the dogs hold the sled back themselves (`dog_stop` 4.2 arcade / 2.0 sim m/s²); once stopped the hook sets.
  - `Space` = the physical **claw brake**: drags the runners hard (`brake` 7.5 arcade / 3.2 sim m/s²), holds on slopes, and **does not change the called pace** — brake into a corner, release, and the team surges back to the last called pace. Braking to a standstill for 0.35 s also sets the hook, resets the pace to Stand and prints `Whoa! - snow hook set (standing)` (HUD `[STANDING - snow hook down]`, `[CLAW BRAKE]` while held).
- **Standing:** `Z` pulls the hook and moves off at Trot; leaning (`Q`/`D`) pivots in place — `Come haw!` / `Come gee!`.
- **View toggle (`V`):** switches between the third-person chase camera and a first-person musher view (eye 0.95 m behind / 1.5 m above the sled, rigid with it, looking over the dogs; FOV speed kick in both). Verified via MCP: log `view -> first person (musher)`, screenshots `sled_view_tps.png`, `sled_view_fps.png`.
- Verified via MCP: standing drift 0.003 m over 1.5 s; `Z` ×3 → Trot → Fast trot → Lope; `S` ×3 → `Easy!` → `Easy!` → `Whoa! - pace: Stand`, sled coasted to a stop then `Whoa! - snow hook set`, drift 0.003 m; from Stand `Z` ×3 to Lope, `Space` held 0.7 s dropped speed to 6.7 km/h and releasing recovered to 25.7 km/h with no pace change logged; holding `Space` 3.2 s → `Whoa! - snow hook set`, drift 0.004 m, one `Z` afterwards → `Trot 1/3`.
- Bug found & fixed during the pass: one `abs(s_new)` typo (Lua `math.abs`) broke Tick while braking — caught in the log (`companion_call ... attempt to call a nil value (global 'abs')`).

## 9. Next quickstarts

1. Playtest both tunings (`T`), note what feels off — feeds `06-missing-for-mvp.md` items 1–3.
2. Snow brick stub: tiny Lua snow lookup for sled feel (powder / packed / ice) → then the C++ snow subsystem.
3. Snow-look polish: tie ground snow to the `snow` channel, tune blizzard whiteout, far-distance precipitation.
