# 03 — Snow Simulation (the "Snow Brick")

Part of the [Husky docs](README.md). How weather becomes snow, and snow becomes gameplay (drag, grip, sinkage, trails).

> **Reference prototype:** `D:\Game Dev\snow-simulation` (Rust/Bevy + the `bevy_elements` 0.8.1 crate).
> We port the **model and architecture**, not the code. The crate's README labels itself "vibe coded" (AI-written, test-covered) — read its research notes on GitHub (`bevy-coven/bevy_elements`, `docs/research/snow-cover.md`, `wetness.md`, `trails.md`, `snow-season.md`) before porting equations.

---

## 1. The idea in one paragraph

A **living snowpack** driven by weather. A grid ("the snow map") stores, for each patch of ground, **how much snow there is, how dense/hard it is, and whether it is wet or icy**. A **weather director** feeds it: snow falls, piles up, settles, drifts with the wind, slides off steep slopes, stays off sheltered ground, melts and refreezes. Anything moving over it — paws, sled runners, boots — presses **trails** into it; packed trails become harder and faster; fresh snow slowly fills them back in. Gameplay asks the map *"how deep would this load sink here?"* and gets sinkage → speed, drag and grip. Weather between two shifts is fast-forwarded, so the valley has fresh drifts when you wake up.

## 2. What the reference prototype already does

Facts worth knowing (the parts that earned their keep):

**Weather side**
- A seeded climate scheduler picks hourly weather presets; temperature comes from annual + daily cycles minus 6.5 °C/km of altitude (ridges snowier than valleys).
- Weather can be forced, released back to the scheduler, **forecast** for the next hours, and a multi-day history is kept.
- Everything runs on game time and the whole state (clock, climate, snow state, history) saves and loads.

**Snow map side** (per terrain cell: snow depth, snow-water equivalent → density, pending melt, wetness, shelter)
- Snow accumulates at each cell's own rain/snow split; steep slopes (35–55°) keep less, roofs/cliffs shelter cells, so snow varies naturally across the map.
- Fresh snow starts fluffy (~100 kg/m³) and settles toward ~300 kg/m³ over ~3 days. **Density is the hardness.**
- Warm weather melts snow (degree-day melt); meltwater wets the ground.
- **Wind drift** above ~5 m/s moves snow: surface wind is faster over crests (scoured, icy) and calmer in lee (deep drifts).
- Smoothing/diffusion irons the field out.

**Trail side**
- A local high-resolution window around the focus entity; each "imprint" (foot, wheel) is a size + load and presses a print using the same sinkage math.
- New snow refills trenches exactly by what fell; melt and settling clamp them; drift smooths them.
- You can query *how deep the ground is pressed here* — "has anything passed since the last snowfall?"

**Gameplay query**
- `sinkage_at(x, z, contact size, load)` → how deep this contact would press now.
- Bekker–Wong pressure–sinkage for snow, **capped by compaction to 500 kg/m³** (CRREL 90-9): max sink = depth × (1 − density/500). In 30 cm of fresh powder a 77.5 kg walker sinks 24 cm and slows to ~⅓ speed; in settled snow, 12 cm.
- Queries for terrain height/normal/slope, snow depth, wetness, sinkage, trail depth, wind at a point, weather, forecast, recent climate.

**Demo (not the brick):** a capsule walker on 512 m of terrain, two foot imprints, HUD, automated smoke test.

## 3. Keep / Simplify / Drop / Add

### ✅ Keep — the core of the brick

1. **Weather director** — scheduler, forced presets, forecast, fast-forward. Gold for overnight snow and weather windows.
2. **The snow map** — per-cell depth, density/hardness, wetness/ice; one source of truth for visuals and gameplay.
3. **The snow rules** — accumulate, settle, slope shed, shelter, wind scour & drift, melt (→ wetness/refreeze).
4. **Trails with memory** — compress, harden, refill.
5. **The sinkage calculator** — generalized from a foot to runners and paws.

### ✏️ Simplify

| Prototype | Husky MVP |
|---|---|
| Full water/hydrology (rivers, lakes, puddles, erosion) | A simple **wet / refrozen (ice)** flag so meltwater can become verglas or overflow ice |
| 10 weather presets, temperate + alpine climates | **Permanent winter, 3 states:** clear, light snow, blizzard (overcast later) |
| Realistic meteorological model | A believable, readable weather sequence + forecast |
| Whole world simulated live | Live only around the player / active zone; **fast-forward** for the rest |
| Fancy snow visuals everywhere | Gameplay numbers first; visuals after |
| 0.5 m simulation cells | **1–2 m gameplay cells**; fine detail only where it pays |

### 🗑️ Drop (for now)

- The walker demo, its HUD, its smoke scripts.
- Rain, lightning, dust storms, puddles, erosion, rainbows, stars.
- Voxel snow, snow on every roof/tree/rock (weathered materials), parallax footprint rendering.
- 31-day climate history and fine climate harmonics.

### ➕ Add — needed for a sled game, not in the prototype

- **Sled runners:** long, thin contacts sampled along their length; lateral grip vs sliding; **cross-slope (devers) slide**; claw brake bites in powder but skates on ice; drag grows with sinkage and load.
- **Dog paws:** sinkage per paw; deep snow costs **stamina** — breaking trail is real work, a packed trail is a gift.
- **Readable surface classes** derived from the fields: *powder, packed trail, wind slab / crust, blue ice, bare ground/rock* — the player can learn what each looks like and what it does.
- **Snow as a virtual soft layer** over the hard terrain: physics collider stays the terrain; effective support = terrain height + sinkage(load, snow state). No collider rebuilds.
- **Melt → refreeze ice:** verglas on fjord roads, overflow on frozen lakes (flag-based, no full water sim).
- **Fast-forward between shifts:** overnight snowfall or a blizzard re-dresses the valley; forecast board tells you what's coming.
- **Zones:** every zone of the 12 × 12 km world owns its snow map; only active zones simulate live, the rest carry a saved summary/seed.

## 4. Data model sketch

**Per cell (gameplay grid, 1–2 m, per zone)**

| Channel | Meaning | Used for |
|---|---|---|
| `depth` | Snow height, m | Visuals, max sink, snow fill of trails |
| `swe` (water equivalent) | `density = swe / depth` | Hardness, sinkage, settle/melt accounting |
| `wetness` / `ice` | 0–1 wet, or frozen crust flag | Grip, verglas, refreeze |
| `compaction` | 0–1 packed trail | Trail resistance & grip |
| `shelter` / `exposure` (static) | Roofs, cliffs, forest, slope shed | Where snow can pile up |

**Derived on query:** density, sinkage(load, contact), surface class, friction/grip, drag.

**World state:** date/time, current weather + scheduled chain, forecast, active zone snow maps, per-zone climate settings, saved summaries for unloaded zones.

## 5. How it plugs into Husky

- **Meteo source = the engine Environment, not a second weather stack.** Spartan already provides the clock, sun/moon from latitude/longitude, clouds, wind, rain, air/road temperature and a per-world climate (`EnvironmentSettings`, editable in the World Environment panel and — since pass 2 — from Lua `World.SetLocation/SetClimate/SetTimeScale` and MCP `world_set_environment`). Our companion script's `clear / light_snow / blizzard` presets drive that Environment; the snow brick will read wind, temperature, cloud cover and the **`snow` channel** from it every step. `snow` (0..1) is a Husky addition to `EnvironmentSettings`, a sibling of `rain` that leaves rain/wetness untouched (rain stays available for freezing rain or future seasons) — exposed as Lua `World.SetSnow/GetSnow`, MCP `snow=`, and an editor slider. Today a `snowfall_emitter` entity with the built-in `Snow` GPU particle preset visualises the channel; the snow brick will consume it for accumulation/drift/melt. What we add on top: the ground simulation below and (later) ground snow cover in the terrain material.
- **Gameplay truth runs on the CPU** (C++ snow subsystem) so 200 Hz physics and Lua query current values — not a stale readback from the renderer. Renderer reads the same maps for looks (snow amount per cell in the terrain material; trail visuals later).
- **Lua API sketch:**
  `Snow.DepthAt(x, z)`, `Snow.DensityAt(x, z)`, `Snow.ClassAt(x, z)`, `Snow.SinkageAt(x, z, halfExtents, load)`, `Snow.TrailDepthAt(x, z)`, `Snow.Compact(x, z, ...)`, `Snow.ForceWeather(preset)`, `Snow.Forecast(hours)`, `Snow.FastForward(hours)`.
- **Physics tick:** sample contacts along the runner length and at each paw; smooth and predict a few centimetres ahead so 4–8 m/s sleds don't judder.
- **Ties into existing pillars:**
  - Weather MVP = clear / light snow / blizzard; blizzard = visibility + active drift + trails filling in.
  - Contracts: fragile parcel (bumps, cross-slope), heavy transport (sinkage, drag), mountain delivery, urgent passenger.
  - Adventure: forecast board → weather window; resting at a refuge changes the world outside.
  - Biomes: mountains = more snow at altitude (lapse rate); fjords = wind scouring and ice; volcanic zone = warm ground patches; pack ice = its own later layer (leads, fragile ice).
- **Two timescales:**
  - *Slow (game days):* weather scheduler + fast-forward between shifts → zone snow state for the start of the next shift.
  - *Live (90 s – 20 min contract):* active snowfall, wind drift, trail compaction, melt/refreeze at the margins.

## 6. MVP subset vs later

**MVP (handling spike → vertical slice)**
- One zone (2 × 2 km), 1–2 m grid; channels depth, density, wetness, compaction.
- Rules: accumulation, settling, slope shed, shelter, wind drift, melt; 3 weather presets + force / forecast / fast-forward.
- Trail compaction from runners and paws; trail refill by snowfall/drift.
- Sinkage for runner contacts and paws; surface classes powder / packed / ice.
- Save/load of zone snow summary.

**Later**
- Per-zone streaming across the full 12 × 12 km world.
- GPU port / high-res visuals, snow particles and blizzard look.
- Ice & verglas, lake overflow, wind slab breaking under load.
- Dog stamina coupling; pack-ice layer (leads, fragile ice, pressure ridges).

## 7. Guardrails

- **Don't let the sim become the game.** If a rule doesn't change a visible or gameplay decision, cut it.
- Decouple simulation rate from frame rate; integrate in game time.
- Tune the feel multipliers in the handling spike: fresh powder should hurt, packed trails should sing.
- The handling spike only needs a **tiny stubbed snow field** (depth + hardness lookup) to feel drag/grip — build the full brick for the vertical slice, not before.
