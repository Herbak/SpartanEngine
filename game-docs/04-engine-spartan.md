# 04 — Engine: Spartan Engine Assessment

Part of the [Husky docs](README.md). Why Spartan fits, what's missing, and how we work with it (and an AI dev partner).

---

## 1. Why it fits

Facts from the engine's README/docs (checked while writing this doc; Spartan is actively developed by one engineer, Panos Karabelas):

| Game need | Spartan Engine today |
|---|---|
| 15–25 km streamed world | Streams 33 × 25 km worlds with camera-driven terrain-tile streaming (11M+ foliage instances in the showcase) |
| Sled trails, route networks | Catmull-Rom `Spline` component: terrain-conforming extrusion, junctions, instanced props, `SplineFollower`; procedural roads |
| Arctic light / day-night | Sun positioned from date, latitude, longitude; time of day; volumetric clouds, froxel fog, wind |
| Snowy terrain with zones | Heightfield terrain with sculpt layers, 8 rule-driven ground layers (slope/altitude/curvature/…), painted masks, GPU-scattered vegetation, physics heightfield, tire-driven terrain deformation, live **global** snow/wetness Surface control |
| Physics | PhysX at fixed 200 Hz, CCD, cloth, destruction; custom bodies via `BodyType.Custom`; fixed-step callbacks |
| Gameplay scripting | Lua 5.4 + visual scripting compiling to Lua; world companion scripts; reload; examples |
| HUD | Immediate-mode `Hud` drawing from Lua (rects, text, lines, fonts) |
| Weather | Environment date/time, clouds, wind, rain, puddle/wetness, temperature; weather/switching from Lua |
| Audio | SDL3 3D positional audio, streaming, reverb, mixer groups, procedural synthesis |
| Particles | GPU particle system with collision, soft blend, flipbooks, bursts, turbulence |
| Input | Keyboard, mouse, gamepads, wheels, rumble |
| Shipping | Standalone runtime, game builder packaging, Steam achievements/stats/cloud saves, Windows/Linux/macOS/Web (WebGPU) |
| Scripted scenes | Sequencer for cinematics/camera |

## 2. Gaps and how to close them

| Gap | Plan | When |
|---|---|---|
| **Sled physics ≠ car physics** (200 Hz vehicle sim is a car model) | Custom sled rigid body on PhysX: runner lateral grip, slope slide, claw brake, gangline pull. Lua first, C++ only if needed. | Spike |
| **Living snow simulation** (weather-driven snowpack, trails, sinkage) | Own C++ "snow brick": CPU gameplay grid first (depth, density, wetness, compaction, sinkage queries), visuals later. Model ported from the `snow-simulation` prototype — see [03](03-snow-simulation.md). | Spike (stub) → MVP |
| **Weather is rain-flavoured** — no snowfall/blizzard visuals built in | Snow particles via `ParticleSystem`; blizzard via fog/wind/particles/camera; ground snow comes from the snow brick, rendered through the terrain material. | Vertical slice (basic) → polish |
| **No RVT equivalent**; snow control is global | Snow amount per cell from our own snow maps sampled in a custom terrain material (C++ shader work). If it becomes a swamp: global Surface control + layers + decals. | Post-MVP for per-cell visuals |
| **No Houdini Engine plugin** (file-based workflow) | Export heightmap, trail centerlines (→ splines), scatter/placement from Houdini/scripts; write importer. | 1.0 prep |
| **Dog team animation/rendering** (4–16 dogs) | Skinned meshes + `Animator` (blend, IK) exist; build team rig/controller, LODs, instancing/animation sharing for distance dogs. Art budget is the real cost. | Spike → MVP |
| **Terrain scale** — default terrain ~510 m across, 8-bit heightmap import | Build zones as tiled/streamed terrain sets; 16-bit or code-driven heightmap import for larger elevation ranges. | 1.0 prep |
| **Runtime UI** is immediate-mode primitives | Hand-built Lua HUD/menus; extend C++ UI if kennel screens need more. | MVP+ |
| **One-maintainer engine, fast-moving upstream, no support queue** ("built for veterans") | Fork + pin a release; custom code in own modules/Lua files; merge deliberately; AI partner reads engine source directly. | Day one |
| **License** — Spartan Engine License 2.0: free for noncommercial; free commercially until a product earns $1M, then 3% of revenue above $1M (orgs under $25M/yr). Read `license.md` for exact terms. | Re-read before release. | Before 1.0 |

## 3. Why Spartan is unusually suited to an AI dev partner

- **Agent-legible codebase:** single C++ repo, `docs/` written to be read, `worlds/` full of small examples, consistent style.
- **Built-in MCP bridge** to drive a live instance: terrain sculpt/paint, spline roads, entity/component edits, `execute_lua`, input injection, console/profiler reads, screenshots + compare, headless smoke tests.
- **Verification tooling:** start-up smoke test, GPU smoke-test suite, CI across D3D12/Vulkan/WebGPU/Linux/macOS.
- "No support queue" matters much less when the partner can read the source and look at the result.

## 4. What the AI partner does *not* fix

1. **Feel and taste** — whether the sled handles well, dogs are charming, a contract is fun. You play and decide; the agent implements and instruments.
2. **Art and animation content** — dogs, gaits, harness, sled, characters, audio. Agents help with rigs/pipelines/procedural gait; quality animation is human or commissioned work.
3. **Discipline** — main failure mode is breadth: ten half-working systems and no fun build. Tight milestones, playable build each time, smoke tests before "done".

## 5. Operating rules with the AI partner

1. **Fork and pin a release.** Own modules, minimal core edits, deliberate merges.
2. **Lua first, C++ only when forced.** The snow brick and sled controller are the justified C++/engine-adjacent work; everything gameplay-facing stays in Lua.
3. **Use the loop.** Bridge edits (never hand-edit `.world`), screenshots before/after visual changes, dev + release builds (warnings are errors), smoke test each milestone.
4. **Prove the loop before the game:** build/launch a dev instance, connect the bridge, load a world, run Lua, take screenshots, iterate.
5. **UE5 remains the alternative** if the priority shifts to out-of-the-box Houdini Engine, RVT and asset ecosystem with no engine C++ — but it is heavier and less agent-legible.
