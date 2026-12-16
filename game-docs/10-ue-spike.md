# 10 — Unreal Engine 5.9 spike (engine decision input)

Time-boxed evaluation (2026-12-16) of **Unreal Engine 5.9** as an alternative to the Spartanfork, after UE 5.9 shipped its experimental AI/MCP tooling. Goal: measure the agent loop, the world/snow/control setup, the look, and the content ecosystem with the same Husky slice we already have in Spartan.

Project: `D:\Game Dev\husky-ue\husky` (separate git repo, 4 commits, C++ module `husky`).
Engine: `C:\Users\maelg\Epic Games\UE_5.9` (registered as custom build `5.9`).

## Verdict (recommendation)

**Move to UE 5.9.** The two things that matter most for Husky — a partner-friendly iteration loop and a credible path to good-looking snow/wilderness content — both hold up in UE:

- The agent loop (edit C++ / Python level scripting / MCP screenshots / PIE key injection) works and is fast enough: **~30–40 s** for a C++ change (exit editor → UBT build ≈ 11–14 s → relaunch to MCP-ready ≈ 14 s), **seconds** for any world/asset/material edit via Python + MCP, no editor restart.
- The looked-for content path is real: **Frostscape** (snow forest pack) went from "in Fab library" to **143 snow-dusted trees/cliffs/rocks placed in our map in under 5 minutes**, and Fab has dog/sled packs ready to claim.
- The gameplay slice that took days in Spartan (sled control model, HUD, fares, camera) took **hours** in UE C++ — the pace-ladder model ported 1:1 and behaves the same.

Caveats to accept: UE 5.9 is five days old (pin the version; expect experimental rough edges in the AI tools — Live Coding toolset fails silently, editor needs a foreground window for real-time PIE); Fab needs a one-time Epic sign-in; the custom snow simulation (the real Husky differentiator) still has to be written from scratch in C++ (RVT/landscape layer + Niagara + runtime deformation) — UE gives better rendering/normal/lighting tools for it, not the sim itself. Also note UE 6 will remove Blueprints/Gameplay Framework, so keep gameplay in C++ and data assets, not Blueprint graphs.

If we stay on Spartan instead: we keep what already works (snow channel, weather, snow emitter, terrain ground snow, Lua sled prototype) and own the whole stack, but every asset (dogs, sled, trees, animation, audio) and every rendering upgrade is on us. The visual gap seen in this spike is large.

## What was built

| Piece | Result |
|---|---|
| Project | C++ module `husky` added to the Blueprint-only project (`husky.Build.cs`, targets, `husky.h/.cpp`) |
| Map `/Game/Maps/HarborSpike` | 505 × 505 Landscape (2 m quads, 1008 m, ±128 m height), 10.5 m hill at (0, −70 m), imported from a generated 16-bit PNG heightmap |
| Snow material `/Game/Materials/M_SnowSpike` | Procedural graph (MaterialEditingLibrary via Python): macro drift colour lerp, micro roughness noise, high-frequency glint specular |
| Lighting | SkyAtmosphere, sun (`DirectionalLight`, pitch −16°/yaw 100°, 8 lux, warm white, atmosphere sun light, forward priority 1), blue no-shadow fill (`SkyFillLight`, priority −1), real-time SkyLight, ExponentialHeightFog |
| Sled `AHuskySledPawn` | Chaos physics box (2.2 × 0.8 × 0.35 m, 120 kg, pitch/roll locked, frictionless physical material), same pace-ladder model as the Spartan Lua prototype: `Z`/`W` Hike (Stand → Trot → Fast trot → Lope), `S` Easy!/Whoa!, `Space` claw brake (independent of pace), snow-hook standing, lean steering `Q`/`A`–`D`, `V` chase ↔ first-person camera, `T` Arcade/Sim tuning, `R` reset, fare stub (pickup → 90 s → drop-off → tip = time left), terrain slope/cross-slope via 4 line traces |
| `AHuskyGameMode` + `AHuskyHUD` | Default pawn/HUD; canvas HUD panel (title, speed, pace/state, fare, controls, speed bar) |
| Map dressing | `PlayerStart` at (−8, 62 m), 12 trail poles, 4 markers (kennel pad, hill beacon, pickup/drop-off), **Frostscape**: 76 hemlocks, 26 bushes, 26 rocks, 10 cliffs, 5 dead trees placed by script on the landscape |
| Tooling | `tools/ue_mcp.mjs` (CLI for Unreal MCP: Python, arbitrary toolset calls, editor/game screenshots), `tools/ue_fg.ps1` (bring editor to foreground so PIE runs at full rate) |

## Verified in PIE through MCP

- `StartPIE` → `CaptureGameViewport` screenshot: HUD + chase camera on the trail.
- Key injection `Z` × 3 → log: `Hike! - hook up, pace: Trot 1/3` → `Hike! Hike!, pace: Fast trot 2/3` → `Hike! Hike! Hike!, pace: Lope 3/3`; HUD speed 17–26 km/h.
- `S` × 3 → Easy! → Easy! → Whoa! → `Whoa! - snow hook set (standing)` 1.56 s after Whoa! at 120 fps; HUD `[STANDING - snow hook down]`.
- Hold `Space` → HUD `Pace: Lope 3/3 [CLAW BRAKE]`, speed falls to 9 km/h; release → recovers to 15 km/h on the same pace.
- `D` while moving → sled carves right; `V` → first-person musher camera (screenshot); `T` → HUD shows `Tuning: Sim (T)` and back.
- Fare: drove through the pickup sphere → `fare started`; reached drop-off → `fare 1 complete - 54.5 s left, tip 61%`; second fare teleported through both points → `fare 2 complete - 83.5 s left, tip 93%`, HUD `Completed: 2`.
- PIE runs at a steady 120 fps (engine cap) on the RTX 3080 when the editor window is foreground.

## Measured loop times

| Action | Time |
|---|---|
| UBT incremental build (1 file + link) | ~11–14 s |
| Full build of 3 new gameplay files | 13.7 s |
| Editor relaunch → MCP port 8000 listening | ~14 s |
| C++ change to visible PIE change (exit → build → relaunch → PIE) | ~30–40 s |
| Landscape + material + heightmap import + lights (first pass) | one Python call, seconds |
| Material graph rebuild (7 output links, 3 noise nodes) + save | < 2 s |
| Frostscape install (1 GB, 188 assets) via `InstallFabListing` | ~2 min |
| Scatter 143 Frostscape actors on the landscape + save level | 2.3 s |
| Live Coding (`CompileLiveCoding`) | **failed silently** (4.6 s, no diagnostics, no UBT log) — use the exit/build/relaunch loop |

## UE 5.9 gotchas learned

- **.NET Framework 4.8.1 Developer Pack** is required for UBT on this machine (fixed with `winget install Microsoft.DotNet.Framework.DeveloperPack_4`).
- **MCP**: `http://127.0.0.1:8000/mcp`, streamable HTTP, protocol `2025-11-25`; 4 meta-tools (`list_toolsets`, `describe_toolsets`, `describe_tools`, `call_tool`) over 120+ toolsets. Python tool quirks: only the final expression is returned (`print` goes to the Output Log); `get_symbol` takes `name`; call `read_me` once.
- **Background throttling**: when the editor window is not foreground, PIE ticks at ~3 fps (wall clock still advances). The sled's `DeltaSeconds` clamp (0.05 s) turns that into slow motion — always bring the editor to foreground (`tools/ue_fg.ps1`) before driving tests. Not a game issue (standalone runs uncapped/full rate).
- **InputToolset**: `ApplyInput` injects keys by name; presses sent while the window was unfocused/throttled can be delivered later. With the window foreground they register immediately; `heldTicks` 12 for a 0.1 s press confirms ~120 fps.
- **FabToolset**: `SearchFabListings` works without sign-in; `SearchFabMyLibrary` / `InstallFabListing` / `GetFabListingDetails` need a one-time Epic browser sign-in (`FabSignIn`, opened from the editor; persisted afterwards). Installing an asset pack downloads and imports it into `Content/<Pack>`; it is not tracked by git (~1 GB for Frostscape).
- **Frostscape specifics**: `MPC_Season.WinterAmount = 1` turns on the snow-dusted look — set it at runtime in `AHuskyGameMode::BeginPlay` via `KismetMaterialLibrary::SetScalarParameterValue` so the pack stays pristine. Its `MI_Landscape` material renders black on our landscape (expects landscape layer setup); keep our own snow material. Meshes come with materials assigned (bark/leaves/snow slots); hemlocks are ~10 m tall, rocks/cliffs need scaling up.
- **SkyLight**: real-time capture never produced usable ambient (shadows were pitch black). Fix: blue no-shadow `DirectionalLight` fill (`forward_shading_priority = -1`, `atmosphere_sun_light = false`) with the main sun at priority 1 (avoids the "multiple directional lights" warning).
- **Python API notes**: `LandscapeEditorSubsystem.create_landscape` + `import_heightmap_from_file` (16-bit grayscale PNG, export format); landscape material via `landscape.set_editor_property("landscape_material", mat)` (there is no `set_material`); `MaterialExpressionNoise` world input pin is named `World Position` / `Translated World Position`; `MaterialProperty` enum works with `connect_material_property`.
- **C++ notes**: `UCanvas::SetDrawColor` takes `FColor`; build HUD with `FCanvasTileItem` / `FCanvasTextItem` (`#include "CanvasItem.h"`); `GWhiteTexture` needs `RenderCore` in `PublicDependencyModuleNames`; `FrictionCombineMode = Min` + friction 0 physical material keeps Chaos from injecting ground friction (sled model owns drag).
- **PowerShell 5.1** mangles inline JSON quotes passed to native exes — write args to a JSON file and pass `@file.json`.

## Comparison vs Spartan (state at end of spike)

| | Spartan fork (today) | UE 5.9 spike (today) |
|---|---|---|
| World | `husky_harbor` world + terrain, snow ground layer, trail poles, terrain MCP ops | HarborSpike 1 km landscape + hill + 143 Frostscape trees/rocks/cliffs, winter lighting |
| Sled controls | Lua prototype (`husky_sled.lua`): full pace ladder, brake, hook, camera, fare stub | C++ `AHuskySledPawn`: same model verified in PIE |
| Weather/snow | `snow` channel + 3 presets + snowfall particle emitter + terrain snow amount | not started (Frostscape wind/snow materials + UE snow/RVT/Niagara available) |
| HUD | Lua HUD in companion script | Canvas HUD in C++ |
| Assets | almost none (procedural primitives) | Frostscape forests/cliffs/rocks; Fab catalog for dogs/sled; animation system built in |
| Rendering | basic forward DX12 look | full UE deferred lighting, SkyAtmosphere, fog, Lumen-ready, 120 fps cap on 3080 |
| Iteration | edit Lua + run, or C++ rebuild + relaunch | Python/MCP world edits in seconds; C++ exit→build→relaunch ≈ 30–40 s |
| Ecosystem | engine fork + everything custom | Fab marketplace, templates, authored C++/Python APIs, 5.9 MCP toolsets |
| Risks | visual/content gap is on us; small engine feature set | 5.9 is new; experimental agent tools; Blueprint→C++ only (UE 6 direction); engine/launcher footprint |

## Next steps if UE is chosen

1. Freeze Spartan as reference (`game-docs/` design + Lua model as behavioural spec); stop engine work there.
2. Port the remaining control design items (Gee/Haw at forks, On by, line commands) and replace the box with a sled + dog team (Fab packs; retarget animations to the dog skeletal mesh).
3. Snow system in the `husky` C++ module: runtime-fetchable/landscape-layer snow depth + material blend (RVT or landscape layer), trail deformation, Niagara snowfall driven by a weather channel (same 0..1 `snow` model as Spartan).
4. Content: import Frostscape permanently (document the Fab install step), claim/build sled + husky team, audio (wind, paw crunch, musher calls).
5. Build/CI: keep the UBT CLI build, add a `-game` standalone launch smoke test, decide on Git LFS for `Content/`.
6. Pin `5.9` in `husky.uproject` / docs; revisit 5.9 ↔ 6 when UE 6 ships.

## Reproduction quick reference

```powershell
# Build (editor closed)
cmd /c '"C:\Users\maelg\Epic Games\UE_5.9\Engine\Build\BatchFiles\Build.bat" huskyEditor Win64 Development -Project="D:\Game Dev\husky-ue\husky\husky.uproject" -WaitMutex -NoHotReload'
# Launch editor (MCP on 8000 comes up ~14 s later)
Start-Process "C:\Users\maelg\Epic Games\UE_5.9\Engine\Binaries\Win64\UnrealEditor.exe" -ArgumentList '"D:\Game Dev\husky-ue\husky\husky.uproject"'
# MCP helper (from tools/)
node ue_mcp.mjs py script.py
node ue_mcp.mjs shot out.png Lit 1280 720
node ue_mcp.mjs tool EditorToolset.EditorAppToolset.StartPIE "{}"
node ue_mcp.mjs gshot out.png "/Game/Maps/UEDPIE_0_HarborSpike.HarborSpike" 1280
powershell tools/ue_fg.ps1      # bring editor to foreground for full-rate PIE
```
