# 05 — Roadmap, Risks & Open Questions

Part of the [Husky docs](README.md).

---

## 1. Staging / Roadmap

### Phase 0 — Loop test (days)
Prove you + agent can: build & launch Spartan (D3D12), connect the MCP bridge, load a world, sculpt terrain, place entities, run Lua, take screenshots, run smoke tests.

### Phase 1 — Handling spike (2–4 weeks)
- One ~300 m spline trail on sculpted terrain.
- PhysX sled body driven from Lua: runner grip, slope slide, claw brake, gangline pull.
- 4 placeholder dog meshes on a gangline.
- **Two handling presets** (arcade vs sim tuning) to answer the fun question empirically.
- **Snow feel stubbed** from a tiny 2D field (depth + hardness lookup) so runner drag/grip can be felt early — no full snow brick yet.
- Timer + tip HUD.
- **Go/no-go:** does chaining 3 fares feel good? Is the loop smooth?

### Phase 2 — MVP / vertical slice
- Harbor valley zone: **2 × 2 km**, 6–8 km trails, 1 town + home kennel yard.
- Permanent winter, 3 weather states (clear, light snow, blizzard), simplified day/twilight/night.
- **Snow brick MVP** (see [03 §6](03-snow-simulation.md#6-mvp-subset-vs-later)): per-zone snow map, accumulation/settling/drift/melt, trail compaction & refill, sinkage queries for runners and paws, fast-forward between shifts.
- 4–6 dogs, 2–3 archetypes, light basket sled.
- 5 contract types (urgent passenger, fragile parcel, heavy transport, mountain delivery, chained contract).
- Chained arcade shift loop + kennel yard + money/care/reputation basics + saves.
- Contract-route generator inside the authored zone.
- **Demo/validation target:** Steam demo / Next Fest.

### 1.0 — The South (~50 km², ~45 km trails)
- Zones: Harbor, Taiga & frozen lakes, Mountains & plateau, Fjord coast (4 biomes).
- 1 town + 4 villages + hamlet, outposts, 2 refuges, mountain observatory; ~45–55 POIs.
- First expedition: harbor → mountain observatory. Ice-edge outpost in the north to seed the next update.
- Per-zone terrain sets and snow maps; Houdini/script importer + slope audit in CI; per-cell snow rendering in the terrain material.

### Update 1 — North of the Ice Edge (+~33 km²)
- Tundra + deep pack ice: research station, extraction rig, ice camps.
- Full **harbor-to-banquise medical run** becomes real.
- Pack ice on top of the snow brick: leads, fragile ice, pressure ridges, storms — riskiest biome, own release.
- *(If the banquise run must headline 1.0: pull tundra + a starter ice strip into 1.0, deep pack ice stays in the update.)*

### Update 2 — West (+~12 km²)
- Volcanic rift + Icelandic coast: geothermal outpost, refuge, new hazards (verglas, steam, dark snow, warm-ground bare patches).

---

## 2. Risks

1. **Sled handling isn't fun** → mitigated by Phase 1 spike with two tunings, before any art/map investment.
2. **Dog team art/animation cost** → budget early; 4–6 dogs only; consider commission.
3. **AI-partner breadth creep** → milestones, playable builds, smoke tests.
4. **Upstream engine churn** → fork/pin, isolate custom code.
5. **Snow brick scope creep** → keep only rules that change a gameplay decision; stub in the spike, full MVP in the vertical slice; per-cell visuals and GPU work only after the feel is proven (see [03 §7](03-snow-simulation.md#7-guardrails)).
6. **Pack-ice tech (leads, fragile ice)** → own update, after core loop is proven.

## 3. Open questions

- Art situation: self-made, commissioned, or long-term procedural placeholders?
- Team composition and timeline for 1.0 (solo + AI? artist?).
- Is the banquise medical run a 1.0 headline or the first update's headline?
- Final name / setting culture (Norwegian, Icelandic, Sámi-inspired, fictional)?
- Target price/scope: premium small game vs early-access live growth?
- Licensing check before release (Spartan Engine License 2.0).

---

## 4. References

- Spartan Engine repository — https://github.com/PanosK92/SpartanEngine
- Spartan docs index — https://github.com/PanosK92/SpartanEngine/blob/master/docs/README.md
  - Scripting — `docs/scripting.md`
  - Physics & vehicles — `docs/physics_and_vehicles.md`
  - Terrain — `docs/terrain.md`
  - Engine systems (animation, audio, nav, roads, weather, particles…) — `docs/systems.md`
  - MCP bridge — `docs/mcp.md`
  - Testing and CI — `docs/testing_and_ci.md`
  - License — `license.md`
- Snow simulation prototype — `D:\Game Dev\snow-simulation` (Rust/Bevy, `bevy_elements` 0.8.1)
- `bevy_elements` crate — https://github.com/bevy-coven/bevy_elements (research notes: `docs/research/snow-cover.md`, `wetness.md`, `trails.md`, `snow-season.md`)
