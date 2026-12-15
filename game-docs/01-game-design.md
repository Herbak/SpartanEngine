# 01 — Game Design

Part of the [Husky docs](README.md). Covers the core loop, the arcade-vs-sim question, sled/dogs/handling and contracts.

---

## 1. Core Game Loop

### 1.1 Layered design (resolves "arcade vs simulation")

The arcade-vs-sim question is really three separate decisions. They don't have to agree:

| Layer | Make it… | Why |
|---|---|---|
| Controls in the moment | **Arcade** | Wins or loses the player in 10 seconds. Direct steering, weight-shift, claw brake, big camera, loud feedback. |
| Rules and consequences | **Sim-lite** | Where replayability and stories come from: stamina, load weight, weather, cross-slope, cargo care, dog traits, snow. |
| Stakes | **Light / cozy-adjacent** | The kennel is home. Failure costs time, money and pride — not progress. |

**Arcade-forward is the right core.** It matches the Crazy Taxi hook, is instantly readable, and is far cheaper to tune. Arcade does not mean shallow physics: keep real sled behaviours as *flavour* — lateral slide, being dragged downhill on devers, momentum, claw brake, dogs leaning into a turn — scaled for generous recovery. Skill ceiling comes from lines, weather and momentum, not from fighting the controls.

**Settle "which is more fun" empirically, not on paper.** Build the 300 m handling spike with two tuning presets (grippy/arcade vs loose/sim), chain fares in both for 10 minutes, and pick. Prediction: arcade wins the hot seat; sim-lite rules keep players around after hour two.

### 1.2 The shift (don't break the chain)

Crazy Taxi's magic is the continuous chain: finish a fare, the next one is nearby, the timer extends, tips bank. **Do not send the player back to a menu/kennel between every fare.**

- **Arcade shift:** 4–6 chained fares (~1.5–2.5 km driven, 8–12 min) → then return to the kennel to bank, feed, rest, re-team.
- **Expedition:** one long multi-leg contract with refuges as checkpoints (see §1.4).

### 1.3 Replayability sources

Not from map size or stat count — from the same world generating different decisions:

- **Contract × weather × time of day × load × team.** One trail in a blizzard at night with a fragile crate is a different game from the same trail at blue hour with an urgent passenger.
- **Contract types as different skill tests** (see §3).
- **Dogs as characters with traits**, not numbers: a lead who stays steady in blizzards, a strong hauler, a sprinter who burns out. Makes kennel choices meaningful and produces stories.
- **Readable results screens:** "lost 14 s on the ascent, tipped the crate on the devers" — players retry when they know *why* they lost.
- **Grades, tips, medals, chained shifts** — the arcade mastery chase; then reputation tiers and unlocks for the long game.
- **Procedural contract routes** inside the authored world (see [02 — Constrained procedural generation](02-world-and-map.md#7-constrained-procedural-generation)) — cheap, high-value variety.
- **A world that remembers:** snow that drifts, melts and refills trails, so the same route changes day to day (see [03 — Snow simulation](03-snow-simulation.md)).

### 1.4 Making a run feel like an adventure

Example: *transport health packs from the harbor village to the scientific team on the pack ice.* Same controls, same dogs, same physics as a 90 s fare. What changes is **framing, pacing and consequence**:

1. **Preparation as ritual** — pack the medical crates, choose dogs, check weather, leave at dawn. The kennel *is* in the harbor village, so departure is emotional.
2. **Journey with phases, not a stopwatch** — village → forest trail → mountain pass / fjord coast → refuge → research post. Pressure comes from a **weather window or daylight clock**, not a fare timer. The blizzard is a visible approaching threat, not an instant fail.
3. **Landmarks and arrival** — station lights or radio tower as a distant goal; in a blizzard, markers and the lead dog matter. Arrival is a *moment*: music drops, lights come on, scientists come out, dogs panting in the snow.
4. **One or two real decisions** — rest at the refuge or push on? Exposed shortcut or safe detour? Cross-slope ridge with fragile cargo?
5. **Soft failure and continuity** — turning back, losing time, damaged cargo, exhausted dogs. Then reputation, unlocked contracts (the station becomes a hub), and dogs who remember the run.
6. **Tone contrast** — arcade fares can have loud HUD, combo pop-ups, upbeat music; expeditions strip the HUD down and let the world carry it. Two presentation modes over one game.

### 1.5 Races

Keep racing as **festival events** (4–8 km sprint loops, 4–6 dogs, speed builds) that feed money and reputation back to the kennel — not as the campaign spine. Races are consumed once and reward a different emotional tone (competition) than the differentiator (delivery + caring for dogs). Long-distance "Iditarod" style racing arrives later as multi-stage expedition events, not a bigger map.

---

## 2. Sled, Dogs, Handling

**Team sizes**
- Minimum: 2 dogs
- Standard: 4–8 dogs
- Race / long-distance: 12–16 dogs (later)

**Breed / performance types:** Siberian Husky, Alaskan Malamute, Greenland Dog, Samoyed; performance types like Alaskan Husky, Eurohound, Greyster.

**MVP:** 4–6 skinned dogs, **2–3 archetypes** — versatile husky, fast sprinter, strong heavy-hauler.

**Sled types:** low sled, built-up sled, racing sled, basket sled, kicksled. **MVP:** light basket sled or kicksled; racing and expedition sleds later.

**Dog team is the biggest art/tech risk.**
- 4–6 skinned dogs running together, gaits (trot / lope / brake / turn), harness deformation, gangline/tugline rendering.
- 12–16 dogs later means LOD and instanced/procedural animation.
- Agents can help with rigs, procedural gait and pipelines, but quality dog animation is human/asset work — budget for commission or procedural tricks.

**Handling model (arcade baseline).**
- Direct steering of the team + weight-shift/lean + claw brake. Command *flavour* (hike / gee / haw / whoa barks) for style and tips, not authentic command simulation.
- Momentum matters (heavy load = slower acceleration), turns are forgiving, recovery is generous.
- Skill ceiling: lines, momentum, reading cross-slope (devers), timing the brake, smooth driving for fragile cargo and passengers.
- Sled is **not** a car: PhysX rigid body + custom runner lateral grip / slope slide / gangline pull. Prototype in Lua on a PhysX body before any C++.
- The snow under the runners is a gameplay input: fresh powder drags and sinks, packed trails are fast, wind slab and blue ice change grip and braking (see [03 — Snow simulation](03-snow-simulation.md)).

---

## 3. Contracts & Economy

**MVP contract types**
1. **Urgent passenger** — classic Crazy Taxi timer; smooth driving earns tips.
2. **Fragile parcel** — careful driving matters (bumps, tumbling, cross-slope).
3. **Heavy transport** — rewards strong dogs; tests load/team power.
4. **Mountain delivery** — slopes and cross-slope.
5. **Chained contract** — multi-stop combo.

**Later:** long-distance supply, rescue, storm/night contracts, scientist transport, medical evacuation, lost sled recovery, eccentric clients, seasonal/community events, training and reputation contracts.

**Design notes**
- 90 s fare at 12 km/h ≈ **300 m route**; good play at 15–18 km/h arrives early for a big tip.
- Each contract type is a *modifier set* on the same handling model, not a new mode.
- Tips/combos come from clean corners, fast pickups, comfort, near-misses, efficient chaining.
- Kennel money sinks: dog care/feeding, gear (headlamp, blankets, booties), sled upgrades, new dogs. Keep choices legible: 4–6 dogs should feel like characters, not spreadsheet rows.
- **Kennel as a place, not a spreadsheet:** a small 3D yard (dog houses, walk past your dogs, pick the team, load the sled, drive off) is the emotional hook and market differentiator. Keep it to one small yard for MVP.
