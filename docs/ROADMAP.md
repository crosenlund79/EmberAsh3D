# Ember & Ash (EmberAsh3D): roadmap and backlog

**As of:** 9 December 2026
**Design baseline:** [`GAME_DESIGN.md`](GAME_DESIGN.md) v0.2

> **Nothing in this file is authorized.** It sets out a proposed order of work so that the owner can choose milestones. Each milestone starts only when the owner explicitly commissions it. Before it starts, re-read the constitution and classify the milestone as `CLAUDE.md` §2 requires.
>
> What exists today is in [`IMPLEMENTATION_STATUS.md`](IMPLEMENTATION_STATUS.md). How the legacy design maps onto the new one is in [`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md).

The roadmap has three tracks that can advance independently, and one convergence point.

## Track D: design decisions (owner)

The constitution (§12) says to resolve these, **in this order**, before large-scale gameplay work. Each needs a short design paper, the owner's decision, and then a constitution revision (version bump and decision-history row). Nothing here is to be implemented while it is still open.

| # | Topic | Depends on | Key open decisions (constitution §) | Legacy material to consult (read-only) |
|---|---|---|---|---|
| D1 | Population lifecycle | — | Births, aging, immigration, succession, replenishment, caps, timescale, monster ecology (§5.3) | `living.gd`, `companies.gd`, `village_life.gd`, adventurer retirement and newcomers |
| D2 | Undead creation and recruitment | D1 | Hireling origins, costs, undead types, classes, fate of captives (§6, §7) | Hirelings and expeditions (field staff), apprentices (worker profiles) |
| D3 | Essence and magic | D1, D2 | Essence categories, quantities, storage, ritual cost, depletion, compatibility, imbuement limits, extraction consequences (§6). Mythical powers (§8). | Affixes, rarity, refinement, runesmith, arcanist and alchemist specialists |
| D4 | Expedition resolution | D2, D3 | Resolution maths, party caps, concurrency, recovery, death, equipment recovery, intelligence channels, observed combat (§7) | `expeditions`, `sponsor.gd`, adventurer simulation, danger models |
| D5 | Nemesis progression and victory | D4 | Victory conditions per pillar, institutions vs individuals, succession, recovery of a defeated pillar, the world after Chaos (§9) | Mayor and militia, reputation, the legacy two-civilization outline (superseded) |
| D6 | Secrecy | D1, (D5) | Transformation controls, evidence spread, suspicion decay, discovery consequences, whether exposure can end the campaign (§3) | Personality, rumours and Lore; reputation |

Also open, outside the §12 agenda:

- Underforge layout, ritual stations, use of the undead accommodation and unlock progression (§4). Capacity is decided (four cells, v0.2). Operation 003 built a placeholder layout.
- The town's final district map and building inventory (§10). Operation 003 built a working model of four districts and 19 establishments (`TOWN_INVENTORY.md`); the town's true size is deliberately unspecified.
- The narrative relationship between Brannoc and the necromancer, their backstories, and the inner-voice lines (§3, v0.2).
- Port strategy for selected legacy systems (§11 v0.2 lists what to retain, what is obsolete, and that the Reliquary and romance systems are unresolved).
- The exact form of personal mythical-creature encounters (§8).

## Track V: visual and technical (needs no unresolved design decisions)

These continue the pilots. They add no gameplay mechanics, but each still needs the owner's go-ahead as a milestone.

| # | Item | Why | Notes |
|---|---|---|---|
| V1 | **Profile on real GPUs** (mid-range and integrated, Windows) | Every frame time so far is from a software renderer. Operation 004's F3 overlay shows what to read. Decides whether V3 is needed now. | Pilot 002 recommendation 1 |
| V2 | ~~Fix the playtest observations: character gliding, Z-fighting on interior floors~~ | **Done in Operation 003** | Causes and measurements in `OPERATION_003.md` §4 |
| V3 | Greedy meshing with shader-side colour noise, bevel and AO | **The one fundamental bottleneck left after Operation 004** (triangles: about 2.5–7 M per view). Likely 3–6× fewer on walls, floors, roofs and terrain. Changes the mesher and shader only. | Pilot 002 recommendation 2; `OPERATION_004.md` §7 (recommended next technical step after V1) |
| V4 | Ship a pre-baked mesh cache | Since Operation 004 the first view comes after about 6 s and the rest bakes in the background, but a new machine still voxelises for about two minutes of CPU. The compact cache (332 MB for the town) is small enough to ship. | Pilot 002 recommendation 3 |
| V5 | Square, adjacent diorama tiles | §10 | **Done in Operation 003** (four 48 m districts). Operation 004 shows one district at a time and removed the neighbour tier. Open: more districts. |
| V6 | Underforge visual study | §4, §10 | **Done in Operation 003** as a placeholder layout (separate diorama, purple furnace under the forge, four cells, sealed door, pond passage). |
| V7 | Dual-form visual study | §3 | **Done in Operation 003** (appearance and a rule-free demo toggle only). |
| V9 | Sitting, kneeling-at-work and lying poses; card players seated | Operation 003 limitation: people at tables stand | Presentation only |
| V10 | Seamless loop points for the converted ambience loops | Some Ogg loops may click at the seam | Audio presentation |
| V11 | Time-of-day cycle in place of the day ↔ night toggle | §10 dark nights | Needs a decision on the clock (simulation time) |
| V8 | Art-direction decisions on hardware: voxel sizes per tier, night brightness, aura strength | Pilot 002 recommendation 4 | Needs V1 |

## Track M: migration foundations (needs an explicit scope decision)

The constitution (§11) forbids full migration until its scope is authorized. Once it is, the sensible order is:

1. **Decide the port strategy.**
   - Port DNDBlacksmith's pure-logic systems (Godot 4.3, `scripts/systems/*` over a JSON-serialisable `Game.state`) to this project, or rewrite them against the new premise?
   - What is the policy for legacy saves? A clean break is likely, because the premise changed.
2. **State model and event bus.** One serialisable world state that the voxel views only subscribe to. This keeps simulation independent of rendering (§10).
3. **Item identity, provenance and Lore first.** These are agreed direction (§6), engine-independent and heavily tested in the legacy code.
4. **Then the systems the chosen vertical slice needs**, after Track D has settled their rules.

## Convergence: the candidate vertical slice (proposal only)

Constitution §12 describes a candidate slice. It would connect:

1. a public craft transaction;
2. a dispatched undead expedition;
3. a returned bound captive;
4. one extraction and imbuement cycle;
5. the resulting equipment decision.

It depends on D2, D3, D4 and parts of D1 and D6, on Track M steps 1–3, and on V6. **It is a proposal, not a commissioned milestone.**

## Backlog (unscheduled, recorded so it is not lost)

- ~~Functional town buildings, multi-storey buildings and floor cutaway~~: presentation done in Operation 003 (no services or mechanics).
- Lightning aura arcs are thin line segments; they need a better effect.
- Villager crowd avoidance and sitting or lying poses.
- Re-examine the Ink & Parchment / Gothic Noir UI rule "never horror-dark" against the darkness-mode identity (see `DESIGN_RECONCILIATION.md` §2).

## Change history

| Date | Change |
|---|---|
| 2026-12-08 | First version, written when the Game Design Constitution v0.1 was adopted. |
| 2026-12-08 | Operation 003: baseline v0.2; V2, V5, V6, V7 done (presentation); V9–V11 added; open design items updated. The next operation is not authorized. |
| 2026-12-09 | Operation 004 (performance): V1 and V3 re-prioritised as the next technical steps; V4 and V5 notes updated. The next operation is not authorized. |
