# 02 — World & Map

Part of the [Husky docs](README.md). Covers map size, layout, zones, terrain rules, weather and constrained procedural generation.

---

## 1. Travel-time math

- 12 km/h = **200 m/min** → **1 km ≈ 5 minutes** of sledding.
- 90 s fare ≈ 300 m; a chained 5-fare shift ≈ 1.5–2.5 km, 8–12 min.
- Rule of thumb: distance is cheap, **travel time is the currency**. Size everything in trail-km, not km².

## 2. Full-world target (design on paper now, build over time)

**12 × 12 km bounding box (~140 km², ~100 km² usable land and ice), ~60–70 km of marked trails, ~18 named places — of which only ~30–35 km² is hand-polished trail corridor.**

Longest trip (harbor → far pack-ice station, ~15 km of winding trail) = **70–90 minute expedition**, split by refuges into 15–25 minute legs. That is the upper limit of what to ask of a player in one run.

## 3. Layout (north up)

```
            N ── frozen sea ───────────────────────────────
   ┌────────────────── PACK ICE ────────────────────┐
   │  ice camps · research station · extraction rig │  ~4 km
   ├───────────────┬────────────────────────────────┤
   │    TUNDRA     │  refuges · old outpost         │  ~2.5 km
   ├──────────┬────┴──────────────┬─────────────────┤
   │ VOLCANIC │    MOUNTAINS      │   FJORD COAST   │
   │ RIFT     │  centre → S-E     │   villages, sea │  ~4 km
   │ + coast  │  plateau · pass   │   ice roads     │
   ├──────────┴────┬──────────────┴─────────────────┤
   │  TAIGA · FROZEN LAKES & RIVERS · villages      │  ~3 km
   ├────────────────────────────────────────────────┤
   │  HARBOR TOWN · HOME KENNEL   (south bay)       │  ~1.5 km
   └────────────────────────────────────────────────┘
```

## 4. Zones

| Zone | Biome | Area | Trails | Named places | Stage |
|---|---|---|---|---|---|
| Harbor & home valley | Taiga coast | 6 km² | 8 km | Harbor town (home kennel), 1 hamlet | **MVP core 2 × 2 km** |
| Taiga & frozen lakes | Boreal forest | 15 km² | 14 km | 2 villages, 1 lodge | 1.0 |
| Mountains & plateau | Alpine | 16 km² | 11 km | 2 refuges, high observatory, 1 scripted technical pass | 1.0 |
| Fjord coast | Fjord / coast | 15 km² | 10 km | 2 fjord villages, 1 outpost, sea-ice shortcut | 1.0 |
| Tundra | Tundra | 13 km² | 7 km | 1 refuge, 1 old outpost | Update 1 |
| Pack ice | Sea ice | 20 km² | 10 km | Research station, extraction rig, 2 ice camps | Update 1 |
| Volcanic rift | Volcanic coast | 12 km² | 8 km | Geothermal outpost, 1 refuge | Update 2 |
| **Total** | | **~97 km²** | **~68 km** | **~18 places** | |

**Settlement gradient:** 1 town + 4 villages + 1 hamlet in the south/taiga/fjords → 2–3 refuges in mountains and tundra → 2 outposts + observatory + research station + extraction rig in the north and on the ice. Villages: 3–5 pickup/dropoff points each; refuges: 1–2 plus rest/save; stations: 3–4. Roughly **45–55 POIs** for the contract generator.

## 5. Terrain & world rules

**Slopes**
- Classic trails: mostly **≤ 10%**
- Short technical sections: **12–25%**
- Extreme race passages: up to **~45°**, rare and scripted
- Cross-slope / devers: **5–10%**, risky at 10–15%

**Geography:** mountain chain from centre toward the south-east creating fjords; volcanic rift zone west branching off the chain; villages and port in the south; refuges and research/extraction posts north and on the pack ice.

**Biomes:** boreal forest/taiga, tundra, mountains/plateau, fjord coast, frozen lakes/rivers, volcanic zone, pure pack ice with scientific station.

**Pack ice** (later update): flat but treacherous — pressure ridges, leads/chenaux, fragile ice, wind, isolation.

**Seasons:** permanent winter for MVP. Summer variants later as events/expansions (snow persists only in shaded areas and at altitude).

**Three rules that keep the size workable**
1. **Spine + loops, not a grid.** One north–south trunk trail (the expedition spine) + dense local loops within a 1.5–2 km radius of every settlement for arcade fares + 2–3 alternate passes/shortcuts so weather can close routes. Arcade never leaves the local loops.
2. **Every zone adds one new rule** (otherwise it's the same snow in a different colour):
   - Taiga — trees, frozen-lake shortcuts, tight turns
   - Mountains — slope, cross-slope, braking, scripted steep passages
   - Fjords — sea-ice shortcuts, coastal wind gusts
   - Tundra — whiteouts, navigation by markers and lead dog
   - Volcanic — bare ice, verglas, geothermal steam, dark snow
   - Pack ice — leads, fragile ice, pressure ridges, isolation
3. **Corridor polish, backdrop generation.** ~30–35 km² hand-finished corridor; the remaining ~65 km² is generated/streamed terrain seen from the trails.

**Travel-time sanity check (full world):** harbor → taiga village ≈ 3 km (15 min) → mountain refuge ≈ 4 km (20–25 min) → tundra refuge ≈ 3.5 km (15–20 min) → ice edge ≈ 3 km (15 min) → pack-ice station ≈ 4 km at slower ice speed (25–30 min). Five legs, each a clean contract, together an expedition.

## 6. Weather & day/night

- **MVP weather:** clear/cold, light snow, blizzard. Later: overcast, ground blizzard, freezing fog, ice rain/verglas, aurora borealis (clear-night phenomenon).
- **Day/night:** simplified day, twilight, night; headlamp as unlockable gear. Arctic winter light — long blue-hour twilight, short days, long nights — is a major asset.
- Blizzard is a gameplay state: visibility drops, trail disappears, navigation by markers/lead dog, windchill, and wind physically moves snow (drifts, scoured ridges).
- **How weather touches the ground:** see [03 — Snow simulation](03-snow-simulation.md). The snowpack is simulated as a living map (depth, density/hardness, wetness, trails) driven by the weather scheduler, and gameplay reads it for drag, grip and sinkage.

## 7. Constrained procedural generation

Three different things with very different risk:

| Approach | Verdict | Notes |
|---|---|---|
| **A. Offline world/zone generation from constraints** | Feasible, good long-term investment | Constraints: pack ice on/off, zone count, slope budget, settlement gradient, biome adjacency. |
| **B. Contract-route generation inside an authored world** | Very feasible, **highest value — do early** | Pickup/dropoff pairs from POIs, route over the trail graph under a length/slope/weather budget. Gives replayability in a 3 km² valley with zero terrain risk. |
| **C. Runtime whole-map randomness per run** | Not for MVP | Fights Crazy Taxi route design (landmarks, memorable shortcuts) and multiplies the failure surface. |

**Zone-kit architecture (for A):** each zone archetype (village/port, taiga valley, mountain pass, fjord coast, volcanic rift, pack ice) is a module with **trail connection ports** and tags. A solver composes allowed modules, attaches pack ice at the northern frontier when enabled, and validates before accepting (settlement order, leg lengths, biome adjacency, slope limits).

**Hard part is slopes, not shapes.**
- Generate macro terrain first, then **route trails with slope-aware pathfinding and stamp the corridor**. Classic trails clamped ≤ 10%; technical stretches tagged 12–25%; scripted 45° gates hand-placed.
- Run a **slope audit** (sampled along every spline) in CI — a "classic" contract that secretly climbs a 30% wall is the #1 way PCG breaks the game.

**Engine constraints to design around (see [04 — Engine](04-engine-spartan.md)):**
- 8 ground layers and 512² masks per terrain won't cleanly hold seven biomes in one material set → per-zone terrain/material sets, or extend the engine later.
- No Houdini Engine plugin → generator writes files (heightmap, masks, spline centerlines, placement data) consumed by an importer.
- 8-bit heightmap import is coarse for big elevation ranges → per-zone heightmaps, 16-bit or code-driven import.
