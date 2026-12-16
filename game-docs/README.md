# Husky — Design & Engine Docs

> Working title: **Husky** ("Nordic Crazy Taxi"). Status: concept + pre-production planning.
> Consolidated record of our design and engine discussions.

**Pitch.** A 3D dog-sled delivery game with a *Nordic Crazy Taxi* feel: chained timed fares, tips and combos in a permanent-winter coastal world, wrapped around a light kennel meta where the dogs you care for are the ones pulling your sled.

**MVP shape.** One dense arcade zone (~2 × 2 km) + light kennel meta. Contracts feed money and experience back into the kennel; the kennel feeds better teams and gear back into contracts.

## Locked decisions (so far)

| Decision | Choice | Details |
|---|---|---|
| Core mode (MVP) | Arcade contracts + kennel, one handcrafted zone | [01](01-game-design.md) |
| Controls in the moment | **Arcade** (forgiving, direct, readable) | [01](01-game-design.md) |
| Rules & consequences | **Sim-lite** (stamina, load, weather, cross-slope, cargo, dog traits, snow) | [01](01-game-design.md) |
| Stakes | **Light / cozy-adjacent** (soft failure, reputation) | [01](01-game-design.md) |
| Season | Permanent winter | [02](02-world-and-map.md) |
| Snow & weather | Living snow map driven by weather; MVP 3 states (clear, light snow, blizzard) | [03](03-snow-simulation.md) |
| Engine | **Spartan Engine**, developed with an AI dev partner | [04](04-engine-spartan.md) |
| Map philosophy | Plan big (12 × 12 km), build small (2 × 2 km MVP → zones over time) | [02](02-world-and-map.md) |
| Races | Secondary festival events, not the campaign spine | [01](01-game-design.md) |

## The docs

1. **[01-game-design.md](01-game-design.md)** — core loop, arcade/sim layering, the shift, replayability, adventure formula, races, sled/dogs/handling, contracts & economy.
2. **[02-world-and-map.md](02-world-and-map.md)** — travel-time math, 12 × 12 km world layout, zone table, slopes, weather & day/night, constrained procedural generation.
3. **[03-snow-simulation.md](03-snow-simulation.md)** — the living snowpack brick: what we keep / simplify / drop / add from the reference prototype, data model, Spartan integration, MVP subset.
4. **[04-engine-spartan.md](04-engine-spartan.md)** — why Spartan fits, gaps and how to close them, AI dev partner notes, operating rules.
5. **[05-roadmap-and-risks.md](05-roadmap-and-risks.md)** — staged roadmap (loop test → handling spike → MVP → 1.0 → updates), risks, open questions, references.
6. **[06-missing-for-mvp.md](06-missing-for-mvp.md)** — living checklist of the gaps still to specify before the MVP (gameplay feel spec, tuning sheet, MVP done definition, kennel loop, onboarding, audio/art, UX, production hygiene).
7. **[07-code-architecture.md](07-code-architecture.md)** — how the repo is organised (Spartan Engine fork + game), engine subsystems, where Husky code goes, build/run/test commands, tracked assets and git workflow, local engine patches.
8. **[08-mcp-quickstart.md](08-mcp-quickstart.md)** — repeatable MCP runbook: boot the bridge, drive `husky_harbor` (terrain, trail spline, markers, script, save, verify), gotchas learned.
9. **[09-mushing-and-controls.md](09-mushing-and-controls.md)** — how real dog sledding works (team roles, sled gear, voice commands) and the controls & orders design for Husky (lean/carve, Hike, claw brake, snow-hook parking, Gee/Haw at forks, On by, no reverse).
10. **[10-ue-spike.md](10-ue-spike.md)** — Unreal Engine 5.9 spike (time-boxed evaluation): what was built, measured loop times, verified sled controls in PIE, Frostscape/Fab install, UE gotchas, and a recommendation on the engine choice.

**Reading order:** README → 01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09 → 10. Each doc stands on its own.
**For AI agents / new contributors:** also read [`../AGENTS.md`](../AGENTS.md) at the repo root.
