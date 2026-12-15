# 06 — What's Missing for the MVP (Gap Register)

Part of the [Husky docs](README.md). A living checklist of what is still unspecified or undecided before an MVP can be built.

> **Prerequisite:** get the dev environment *genuine* first — the Phase 0 loop test (see [05 §1](05-roadmap-and-risks.md#1-staging--roadmap)) and a real world/snow environment running. These design gaps are then addressed in priority order below.

---

## Priority overview

| # | Gap | Priority | Done when |
|---|---|---|---|
| 1 | Moment-to-moment gameplay spec | **P1 — blocks the spike** | A one-pager describes controls, trails, mistakes, camera, HUD |
| 2 | First tuning sheet (rough numbers) | **P1 — blocks the spike** | Every system in the spike has starting numbers |
| 3 | MVP definition of done + scope boundary | **P1** | A written finish line and an explicit "out" list |
| 4 | Kennel loop made concrete | P2 — blocks the slice | Dog model, care, purchases, goals, failure all specified |
| 5 | Onboarding & first 10 minutes | P2 | The first session is scripted on paper |
| 6 | Audio, visual direction & asset plan | P2 | Mood, placeholder strategy and asset wishlist exist |
| 7 | Screens, input, saves, settings, accessibility | P2 | Screen list, save contents, input baseline written |
| 8 | Production hygiene | P3 — start early | Min spec, playtest plan, repo/process agreed |
| — | Setting, story, tone | P3 — not blocking | A one-paragraph world premise and naming |

---

## 1. Moment-to-moment gameplay spec — **P1**

We know the vibe ("arcade Crazy Taxi with sleds"); we don't yet know what the player's hands do.

> **Draft in progress:** controls & orders design lives in [09 — Mushing reference & controls design](09-mushing-and-controls.md) (lean/carve, Hike, claw brake, snow-hook park, Gee/Haw at forks, On by, no reverse). Still to settle: fare timers, tip formula, camera in tight spots, results screen.

- [ ] **Controls & verbs**
  - [ ] Steering: direct team steering (stick/A-D) vs musher commands vs both?
  - [ ] Speed: automatic pull, or throttle/push button, or "hike!" burst?
  - [ ] Brake: claw brake held = drag; does it bite differently in powder vs ice?
  - [ ] Weight-shift / lean: separate input or automatic in turns?
  - [ ] Command barks (hike / gee / haw / whoa): cosmetic style + tips, or mechanical?
  - [ ] Gamepad + keyboard/mouse mapping (baseline: gamepad first?)
- [ ] **Trails vs off-trail**
  - [ ] Free steering everywhere, with trails as fast packed corridors? Or constrained to trail splines?
  - [ ] What happens off-trail in deep snow: slow + stamina drain + risk? How does the player get back?
  - [ ] How readable are trails in poor weather (markers, poles, lead dog, lights)?
- [ ] **Mistakes & recovery**
  - [ ] Can the sled tip / jackknife? How does the player recover?
  - [ ] Collisions: trees, rocks, buildings, other teams — bounce, stop, damage?
  - [ ] Reset / unstuck: "reset to nearest trail point" (like a car reset)?
  - [ ] Timer reaching zero — soft fail (no tip, fare lost, reputation dip) vs hard fail?
  - [ ] Cargo damage states (fragile parcel) — what counts as damage?
  - [ ] Dog exhaustion — warning signs, consequences, recovery.
- [ ] **Camera & feel**
  - [ ] Chase camera framing the team (dogs visible, lines visible); FOV/speed feel; optional hood/first-person?
  - [ ] Camera behaviour on slopes, in blizzards, in tight village streets.
- [ ] **HUD during a fare (arcade vs expedition)**
  - [ ] Arcade: timer, fare/objective, distance/direction cue, tip meter, combo, speed/snow state cue, dog stamina.
  - [ ] Expedition: stripped-down HUD — weather window / daylight clock, markers, cargo status.
  - [ ] How snow state is communicated without a debug readout (visual + audio + tiny HUD cue).

## 2. First tuning sheet — **P1**

Rough numbers are enough to start; the spike refines them.

- [ ] Base trot / fast / sprint speeds (km/h) and acceleration curve.
- [ ] Speed & grip multipliers per snow surface: powder / packed trail / wind slab / ice / bare ground.
- [ ] Stamina: drain per second by gait, load and snow depth; recovery at rest/refuge.
- [ ] Fare timers for a 300 m route (target: reachable at trot, big tip at fast clean driving).
- [ ] Tip formula (time margin + smoothness + passenger comfort) and combo rules.
- [ ] Contract payouts: base + distance + tip; failure penalties.
- [ ] Dog stats: speed, pull power, stamina, per archetype.
- [ ] Upgrade prices (headlamp, blankets, harness, sled tier, new dog) and target shifts-to-first-upgrade.
- [ ] Reputation thresholds and what each tier unlocks.
- [ ] Snow-brick feel constants: fresh-snow slowdown, trail speed bonus, drift depth effect.

## 3. MVP definition of done + scope boundary — **P1**

- [ ] **Finish line**, e.g.: "20–30 minutes of fun; 1 zone (2 × 2 km); 6–8 km trails; 5 contract types; 4–6 dogs; 3 weather states; kennel yard; saves; stable 60 fps on target hardware; a new playtester chains 3 fares unassisted."
- [ ] **Explicitly out of MVP:** breeding, seasons, racing events, 12–16 dog teams, passengers with personalities, multiple zones, pack ice, summer, multiplayer, localization beyond English.
- [ ] **Spike success / fail criteria** (what result makes us commit, pivot the handling, or stop).
- [ ] **Demo goal** (Steam page + Next Fest target date, if any).

## 4. Kennel loop made concrete — **P2**

"Light kennel meta" is carrying too much weight.

- [ ] What a **dog** is: stats + trait? Level/experience? Stamina carried between shifts?
- [ ] What **care** means mechanically: feed, rest, pet, treats, booties — which actually change numbers?
- [ ] **Purchases:** gear list, sled tiers, kennel upgrades, new dogs — with prices and effects.
- [ ] **Goals:** reputation tiers, contract unlocks, next visible upgrade; what keeps a player coming back after 3 shifts.
- [ ] **Failure:** what is lost (money, reputation, time, dog condition); no permadeath for MVP.
- [ ] How the 3D kennel yard flow works: walk up → pick team → check board/forecast → load sled → depart.

## 5. Onboarding & first 10 minutes — **P2**

- [ ] Step-by-step first session: wake at kennel → first dog interaction → tutorial fare → first chained shift → first purchase.
- [ ] How each verb is taught without a wall of text (contextual prompts, one at a time).
- [ ] First goal ladder (1 fare → 1 shift → first upgrade → first expedition tease).
- [ ] What the player sees at the end of a shift (results screen, tips, "why you lost time" feedback).

## 6. Audio, visual direction & asset plan — **P2**

- [ ] **Audio pillars:** panting, paws, runner hiss, harness jingle, wind, barks, village ambience; cozy kennel music vs quiet expedition; blizzard sound.
- [ ] **Visual identity:** palette (blue-hour, aurora, warm windows), UI style, iconography, how snow states read visually.
- [ ] **Asset sourcing:** where dogs (models + gaits), sled, characters, village props, UI art, sounds come from — buy, commission, procedural, placeholder.
- [ ] **Placeholder ladder:** grey-box → capsule dogs → sourced models → final art; what ships in the demo.

## 7. Screens, input, saves, settings, accessibility — **P2**

- [ ] Screen list: boot/main menu, pause, results, kennel board, settings, controls.
- [ ] Save contents: money, dogs & condition, upgrades, reputation, calendar/time, per-zone snow summary, current shift; save slots; versioning.
- [ ] Settings: resolution/window, quality presets, volume, camera sensitivity, invert, key/gamepad remapping.
- [ ] Accessibility / assists: relaxed timers, brighter trail markers, camera comfort, subtitle size.
- [ ] Language plan (English first; French next?).

## 8. Production hygiene — **P3, but start early**

- [ ] **Minimum hardware spec & performance target** (GPU class, frame rate, what quality settings can be turned off; fallback plan if heavy rendering features can't run).
- [ ] **Playtest plan:** who plays, what you observe, what you measure (completion, tips, retries, drop-off points).
- [ ] **Repo & process:** engine fork vs game repo layout, branch/merge rules with upstream, how AI partner work is scoped, tested and accepted; where docs and decisions live.
- [ ] **Milestone tracking:** backlog, definition of done per milestone, time budget.

## 9. Setting, story, tone — **P3, not blocking**

- [ ] World premise in one paragraph: why deliveries matter, who the communities are, what the kennel's place is.
- [ ] Naming: game title, region, town, kennel, dog names.
- [ ] Cultural grounding (Norwegian / Icelandic / Sámi-inspired / fictional) and tone guardrails (cozy, never grim).

---

## Suggested order of attack (once the environment is genuine)

1. Gameplay feel spec → 2. Tuning sheet → 3. MVP definition of done → 4. Kennel loop → 5. Onboarding → 6. Audio/visual/asset plan → 7. Screens/saves/input → 8. Production hygiene → 9. Setting & tone.

Items 1–3 should be settled *with* the Phase 1 handling spike, not before it in isolation — the spike is how we learn the answers.
