# 09 — Mushing Reference & Controls Design

Part of the [Husky docs](README.md). How real dog sledding works, and how it translates into Husky's controls so the game feels **fun but realistic**.

---

## Part A — How dog sledding actually works

### The team is a hierarchy

Dogs run in pairs along a central **gangline**. Each pair is tied in by a **tug line**; **necklines** keep the two dogs of a pair together. Positions have jobs:

| Position | Job |
|---|---|
| **Lead dogs** (front pair) | The intelligent ones. They answer voice commands, find the trail, pick lines in fresh snow and stay calm in a blizzard. |
| **Swing dogs** (behind leads) | Help swing the team into turns. |
| **Team dogs** (middle) | The engine — pure pulling power. |
| **Wheel dogs** (closest to the sled) | Strong, steady dogs that pull the sled around corners and feel its weight. |

### The sled has no real steering

You don't steer runners like a car, and there are **no reins** — the lines only meet the dogs. What a musher actually has:

- **Handlebar bow** in front, with which you hold on and shift your weight.
- **Claw brake** — a metal claw on a rubber pad dragged between the runners; stepping on it digs in and stops you ("Whoa!").
- **Drag mat / brake mat** — a rubber mat stepped on for gentler, adjustable slowing.
- **Snow hook** — a heavy anchor on a rope driven into the snow to park the team; you never leave dogs without it.
- **Body weight & "pedaling"** — leaning into turns, shifting weight to the inside of a curve, pushing with one foot on uphills to help the dogs.
- **Runners** with plastic/teflon shoes — they carve and edge when you lean, like skis.

**There is no reverse.** A sled cannot back up. If you're jammed, you walk forward and lead the dogs around, or call them around in a turn.

### Voice commands

Commands are short, learned by the dogs and aimed mainly at the **leads** (the whole team hears them). The classic English set:

| Command | Meaning |
|---|---|
| **Hike!** ("let's go!") | Start / pick up speed — "mush" is mostly film-speak |
| **Whoa!** | Stop |
| **Easy!** | Slow down |
| **Gee!** | Turn right |
| **Haw!** | Turn left |
| **Straight ahead / Direct / Alright** | Keep to the trail |
| **On by!** | Ignore that distraction (moose, dog, person), keep going |
| **Come gee / Come haw** | Turn the whole team around |
| **Line out!** | Stay stretched at the line before starting |

The words are conventions — each musher trains their own team on their own sounds, so a team may not obey a stranger at all. French mushers commonly use "Hue !" to go, "Stop !" / "Oh !" or "Gauche / Droite" (or keep Gee/Haw) — whatever the team learned.

**A command is a request, not a computer instruction.** If the lead is young, tired, spooked by wildlife, or the wrong dog is in front, the command is ignored. Teams respond to tone and constant praise ("good dogs!").

### The real feel of a run

- Dogs mostly **trot** on long hauls, **lope** on shorter fast runs, walk uphill, and surge downhill where the musher brakes.
- On hills the musher **pedals/pushes** with one foot; on downhills the musher brakes.
- In whiteouts the **lead dogs navigate** — by scent, wind and trail markers — while the musher trusts the lead and calls "Straight ahead / Easy".
- At every stop the **snow hook goes in** before the musher lets go of anything; dogs are praised, checked (booties, snow between toes, snacks), the sled is sorted, then "Hike!" pulls the hook and the run resumes.
- Distractions are constant: wildlife crossing the trail, passing teams, loose dogs, a person on the trail — "On by!" is the most-used command in chaos.

---

## Part B — Controls & orders design for Husky

### Principle: you don't drive the dogs — you drive the sled and talk to the dogs

Real mushing has two channels — body weight and voice — and the controls mirror them, with a contextual twist so every order is a single input instead of a menu.

| Input | Real meaning | In Husky |
|---|---|---|
| **Left / Right** (stick, `A`/`Q` – `D`) | Weight shift & lean — carving runners, holding an edge | **Lean & carve**: the sled's yaw, runner edge and resistance to cross-slope slide. Immediate, always responsive — the core "steering feel" |
| Same Left/Right **at a fork** | **"Gee!" / "Haw!"** to the leads | When a junction prompt is up, the same input becomes a voice order: the leads take that branch. On a single trail, the team follows the trail |
| **Forward** (`W`/`Z`/Up) | **"Hike!"** — a call, not a throttle | **Each press raises the commanded pace one level:** 1 Trot → 2 Fast trot → 3 Lope (max). The dogs accelerate toward that level; nothing moves until the first call |
| **Easy! / Whoa!** (`S`/Down) | Voice orders **down** a step — dogs slow the sled themselves | Each press lowers the commanded pace one level: Lope → Fast trot → Trot → **Stand ("Whoa!")**. Gentler than the claw brake; nothing anchors while still rolling — the hook sets once stopped |
| **Claw brake** (`Space`) | Stepping on the claw brake — physical drag | Hold to drag the runners hard (stronger than the dogs) and hold on slopes. **Independent of the pace called:** brake into a corner, release, and the team surges back to the last called pace. Braking to a standstill also sets the hook and resets the pace to Stand |
| **Standing** (hook down) | Snow hook anchored | Sled holds its position; pace 0. Press **Hike!** to pull the hook and move off |
| **Steer while standing** | **"Come gee / Come haw"** | The dogs swing the sled around in place — a slow pivot. This replaces reverse |
| **`V`** | (camera, not mushing) | Toggle third-person chase view ↔ **first-person musher view** (eye point above the rear of the sled, rigid with it, looking over the dogs; FOV speed kick applies in both) |
| **`R`** | You walked the team back to the trail | Quiet safety reset to the trail start (last resort) |

**No reverse.** A sled can't back up; the stuck cases are covered by: non-solid markers (no wedging on fare targets), pivot-at-standstill (Come gee/haw), open gentle trails, and `R` as a quiet net.

### The pace ladder

| Pace | Call | Arcade target | Sim target | Notes |
|---|---|---|---|---|
| 0 Stand | (start of run / "Whoa!") | — | — | Hook down, holds position |
| 1 Trot | "Hike!" | ~14 km/h | ~12.5 km/h | Economical cruise |
| 2 Fast trot | "Hike! Hike!" | ~20 km/h | ~18.5 km/h | Ears up, pulls harder |
| 3 Lope (max) | "Hike! Hike! Hike!" | ~28 km/h | ~25 km/h | Top speed; will cost stamina first once the snow brick / dog traits land |

Pace discipline is the intended sim-lite skill: lope is fast but expensive, trot is the economical cruise — "do I call the third Hike! for this climb, or save the dogs for the blizzard leg?"

### Commands are single contextual inputs — not a menu

A radial menu of Gee/Haw/Hike/Whoa works, but it breaks flow exactly when the player is busiest (a fork at speed). Instead each order is one input, and only when it means something:

- **Hike** = forward · **Whoa / brake** = back · **Gee/Haw** = left/right at a fork prompt · **On by** = one contextual reaction key when a distraction event is active · **Easy** = optional later (half-brake or corner prompt).
- Fork prompts show Gee/Haw with the branch; distraction events show an "On by!" prompt with a short window — ignore it and the team falters (slows, swerves toward the distraction, loses the line).

### Arcade vs Sim tunings

| | **Arcade** | **Sim** |
|---|---|---|
| Lean/carve | Strong, forgiving | Heavier momentum; cross-slope (devers) slides more |
| Gee/Haw at forks | Instant, always obeyed | Short reaction lag through the leads; fidelity depends on the lead dog |
| Distractions ("On by!") | Forgiving window | Narrow window; young/distracted leads may miss it |
| Feel | First 10 seconds readable, Crazy Taxi energy | Mush like a real musher: plans ahead, trusts the lead |

### Where the kennel becomes gameplay

Lead-dog traits become something you feel every run and shop for at the kennel: **command reliability**, **steady in a blizzard**, **focus around wildlife**, while **wheel dogs** matter in turns and loads. *"Does my lead actually listen when it matters?"*

### Why the fun works

Read terrain → carve with lean → time Hike / brake → call forks early → bark "On by!" through chaos. Bark callouts on screen and in audio ("Hike!", "Gee!", "On by!", "Whoa!") give constant feedback. You're not steering a vehicle; you're *mushing*.

### Prototype status (handling spike → next iteration)

| Feature | Status |
|---|---|
| Lean/carve steering with low-speed pivot (Come gee/haw) | Implemented (yaw + low-speed floor; standing pivot with lean) |
| Pace ladder: Hike! presses step Stand → Trot → Fast trot → Lope | Implemented |
| Easy! / Whoa! (`S`): presses step the pace down; at Stand the dogs hold the sled back until it stops | Implemented |
| Claw brake (`Space`): physical drag, independent of the called pace (brake into a corner, release → team surges back) | Implemented |
| Snow hook: sets after stopping (Whoa! or brake) → Stand, sled holds position | Implemented |
| No reverse | Implemented (brakes only stop) |
| `R` reset to trail start + off-map auto-reset | Implemented |
| View toggle `V`: third-person chase ↔ first-person musher eye | Implemented |
| Fork prompts with Gee!/Haw! | Pending (needs junction prompts on the loop) |
| "On by!" distraction events | Pending (needs a distraction event and reaction key) |
| "Easy!" order | Optional / later |
| Bark callouts & audio | Pending audio pass |
| Lead-dog command fidelity in Sim tuning | Pending dog traits |
