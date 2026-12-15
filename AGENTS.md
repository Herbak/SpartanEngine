# AGENTS.md — Husky

Husky is a 3D dog-sled delivery game ("Nordic Crazy Taxi") built as a fork of **Spartan Engine** (C++20, DirectX 12 on Windows, Lua 5.4 gameplay). This repository *is* the engine fork and the game: engine source, our C++ modules, game worlds and assets live together.

## Read the docs first

There are two documentation folders. Do not confuse them.

### `game-docs/` — the game (ours, edit freely)

Start with [`game-docs/README.md`](game-docs/README.md). It is the index and holds the locked decisions.

| File | Read it for |
|---|---|
| `game-docs/README.md` | Index, pitch, locked decisions, reading order |
| `game-docs/01-game-design.md` | Core loop, arcade vs sim layering, the shift, adventure formula, sled/dogs/handling, contracts & economy |
| `game-docs/02-world-and-map.md` | Travel-time math, 12 × 12 km world, zones, slopes, weather, constrained procedural generation |
| `game-docs/03-snow-simulation.md` | The living snowpack brick: keep/simplify/drop/add, data model, integration, MVP subset |
| `game-docs/04-engine-spartan.md` | Why Spartan, gaps and how to close them, AI-partner operating rules |
| `game-docs/05-roadmap-and-risks.md` | Staged roadmap, risks, open questions, references |
| `game-docs/06-missing-for-mvp.md` | Living gap register — what is still unspecified before the MVP (checkboxes) |
| `game-docs/07-code-architecture.md` | Repo layout, engine subsystems, where Husky code goes, build/run/test commands, local engine patches |
| `game-docs/08-mcp-quickstart.md` | Repeatable MCP runbook: boot the bridge, edit `husky_harbor` via MCP, save/verify, gotchas |
| `game-docs/09-mushing-and-controls.md` | Real mushing reference (team roles, sled gear, commands) + Husky controls & orders design (lean/carve, Hike, brake, snow-hook park, Gee/Haw, no reverse) |

**Rules for agents**

- Before starting any task, read `game-docs/README.md` and the doc(s) relevant to the task.
- If you make or learn a design decision, update `game-docs/` (and tick items in `06-missing-for-mvp.md` when they are settled).
- Write docs in English, plain and concise.
- When `game-docs/` and the code disagree, the code is the truth for *what is*, the doc is the truth for *what is intended* — fix the drift.

### `docs/` — the engine (upstream, reference only)

Upstream Spartan documentation. Treat as read-only: do not edit, it would conflict when merging upstream. Most useful pages:

- `docs/getting_started.md` — generator, build, CLI arguments, `binaries/` layout
- `docs/architecture.md` — source layout and frame loop
- `docs/scripting.md` — full Lua API
- `docs/physics_and_vehicles.md` — PhysX, fixed 200 Hz step, vehicles (`.car`), input
- `docs/terrain.md` — terrain component, layers, scatter
- `docs/systems.md` — animation, audio, navigation, roads/splines, weather, particles, Steam
- `docs/mcp.md` — driving a live engine instance from agents
- `docs/testing_and_ci.md` — smoke tests
- `docs/code_style.md` — C++ conventions
- `docs/editor.md`, `docs/world.md` — editor, worlds, components, prefabs
- `worlds/README.md` — world/resource directory rules

## Repo map (short)

- `source/` — engine C++ (subsystems per folder). Our game C++ goes in new `source/husky/` files; premake globs `source/**` automatically.
- `worlds/` — `*.world` files (flat, tracked). One world = one `.world` + resources folder.
- `binaries/project/<world>_resources/` — a world's scripts, materials, meshes, audio. **Only `husky_*` resource folders are tracked by git** (the rest of `binaries/` is ignored build/download output).
- `data/` — engine data (shaders, engine textures, prefabs).
- `tools/` — engine tooling + MCP server (`tools/mcp/spartan_engine/`).
- `third_party/` — vendored libs (most staged by setup, ignored).
- `game-docs/` — game docs (above).
- `D:\Game Dev\snow-simulation` — read-only reference prototype for the snow brick (do not modify unless asked).

## Build, run, test (quick reference)

Details in `game-docs/07-code-architecture.md`.

```powershell
# Generate solution (first time / after setup changes)
generate_project_files.bat vs2026 d3d12
# Fast regenerate after adding/removing source files
generate_project_files.bat vs2026 d3d12 --skip-setup
# Build development
& "C:\Program Files\Microsoft Visual Studio\18\Community\MSBuild\Current\Bin\MSBuild.exe" spartan.vcxproj /p:Configuration=development /p:Platform=x64 /m /v:minimal
# Run a world
cd binaries; .\spartan_d3d12_development.exe --world ..\worlds\<name>.world --no-steam
# Drive a live instance through the MCP bridge
.\spartan_d3d12_development.exe --mcp-control --mcp-port=47777 --no-steam
# Smoke tests (headless)
.\spartan_d3d12_development.exe --ci-smoke-test          # CPU startup (release exe name: spartan_d3d12.exe)
.\spartan_d3d12_development.exe --headless -ci_test --ci-exit   # GPU smoke suite (needs downloaded sample assets)
```

## Working rules

- **Worlds and assets:** never hand-edit `.world` XML; use the editor or the MCP bridge (`world_load`, `entity_*`, `terrain_*`, `spline_*`, `world_save`, …). Look before and after visual changes (`camera_set_view`, `screenshot_take`). MCP scratch stays in `binaries/cache/mcp/`; never create `binaries/project/mcp/`.
- **Gameplay stays in Lua** (world companion script + entity scripts under `binaries/project/<world>_resources/scripts/`). Drop to C++ only for real systems (snow brick, sled physics, terrain material work) and log any engine-core touch in `game-docs/07-code-architecture.md`.
- **C++:** new files under `source/husky/`; re-run the generator with `--skip-setup` so premake picks them up; follow `docs/code_style.md`; Windows treats warnings as errors; build both `development` and `release` before calling a milestone done.
- **New engine components** must be added to `SP_ENGINE_COMPONENT_LIST` in `source/world/components/Component.h`; Lua bindings live in `source/scripting/`.
- **Git:** work on branch `husky` (never commit on `master`; `master` mirrors upstream). Stage only what belongs to us; no build output, no `binaries/` files outside `binaries/project/husky_*_resources/`. Keep commits small and descriptive. Fetch/merge upstream deliberately, never auto-merge.
- **Definition of done:** code builds clean (dev), relevant smoke test passes, docs updated, and the change was exercised through the live engine (MCP or manual run) when it affects runtime behaviour.
