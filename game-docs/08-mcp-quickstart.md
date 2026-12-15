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
- **Not exposed through MCP yet:** environment latitude/longitude/temperature amplitudes (Arctic setup) — needs a small Lua/C++ hook or world environment edit.
- `terrain_sculpt.bin` and the regenerated material are tracked (they live in `husky_harbor_resources/`); `generated_cache/` is ignored.

## 4. State of `husky_harbor` after this pass

- Terrain: 1022 m tile grid, one gentle hill (crest ≈ 10.4 m) north of centre, flat harbour pad south.
- Trail: `trail_harbor_loop` closed spline, ≈ 460 m, 3 m wide, route-only (no mesh).
- Markers: kennel pad, hill beacon, pickup point, drop-off point.
- Companion script: minimal HUD in play mode.
- Still flat land outside the hill, default ground palette (no snow look yet), starter environment lat/long (37.8° / 18 °C) until Arctic setup lands.

## 5. Next quickstarts

1. Arctic environment hook (lat/long, cold temperature amplitudes, permanent-winter palette) + 3 weather presets driven from the companion script.
2. Sled prototype: PhysX rigid body on the trail, two tuning presets, camera follow, timer/tip HUD.
3. Snow brick stub: tiny Lua snow lookup → then the C++ snow subsystem.
