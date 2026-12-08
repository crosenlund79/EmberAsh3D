# Ember & Ash (EmberAsh3D): implementation status

**As of:** 8 December 2026, commit `82b3aaf` plus the documentation commit that adds this file
**Design baseline:** [`GAME_DESIGN.md`](GAME_DESIGN.md) v0.1

This file records **what exists in this repository** and how it was verified. It does not describe the intended game; [`GAME_DESIGN.md`](GAME_DESIGN.md) does that. Planned work belongs in [`ROADMAP.md`](ROADMAP.md).

Update this file whenever a milestone changes what is implemented. If something is not listed here as implemented, assume it is not.

## Status legend

| Label | Meaning |
|---|---|
| **Implemented** | Runs in the current build and has been checked (build, screenshots or measurements). |
| **Pilot** | Exists only as a visual or technical demonstration. It is not a gameplay system, and it is not built on persistent game state. |
| **Partial** | Some of the design intent is demonstrated; the rest is missing. |
| **Not started** | Nothing in this repository. |
| **Legacy only** | Exists in DNDBlacksmith (read-only) and has not been ported. See [`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md) §3. |

## 1. What the repository contains today

The repository holds two visual and technical pilots in one Godot 4.7 project and one Windows build (`dist/EmberAsh3D_ArtOfAsh_windows.zip`).

| Pilot | Purpose | Main code | Write-up |
|---|---|---|---|
| **Pilot 001: The Art of Ash** | One blacksmith workshop rendered in two directions, stylized 3D (A) and detailed voxel (B), to choose a visual direction. | `src/main/`, `src/core/`, `src/recipes/`, `src/style3d/`, `src/voxel/` | [`ASSESSMENT.md`](ASSESSMENT.md) |
| **Pilot 002: voxel village** | The voxel village "Ashford". Tests zoom LOD, single-building interior reveal, night lighting, magic auras, diorama presentation and performance. | `src/village/`, `src/voxel/vox_bake.gd`, `src/recipes/buildings.gd`, `src/recipes/village_props.gd` | [`PILOT_002.md`](PILOT_002.md) |

**No Ember & Ash gameplay system exists in this repository.** In particular, none of the following exist here:

- crafting, the economy or items with identity;
- NPC memory, adventurers, expeditions or undead;
- secrecy, essence or the Order nemeses;
- a save game.

The "life" in both pilots is a small loop that exists only for presentation: walking to points of interest, lingering, going indoors and going home at night.

## 2. Status against the constitution

| Constitution section | Status | What exists | Evidence |
|---|---|---|---|
| §1 Premise (necro-smith, Order vs Chaos) | Not started | Nothing. The pilots show a public blacksmith and a village only. | — |
| §2 Pillars | Not started (except the visual parts of §10) | — | — |
| §3 Two forms, secrecy, suspicion | Not started | No darkness form, no transformation and no suspicion model. | — |
| §4 Public smithy | **Pilot** | Voxel smithy with a warm orange forge, stations, furniture, a working smith and customers (Pilot 001 workshop reused in Pilot 002). | `screenshots/pilot002/05–06` |
| §4 Underforge, sealed door, pond tunnel, purple furnace, dungeon | Not started | No underground level, sealed door, pond or tunnel. The village has no pond. | — |
| §5 Circle of Life (populations, feedback loop, conservation) | Not started | — | — |
| §5.3 World continues when not rendered | **Pilot** | Villagers inside unselected buildings keep their activity, pose and timers. Simulation ticks are independent of visibility and LOD. This is presentation-only state, not persistent characters. | `PILOT_002.md` §2, §8 |
| §6 Crafting, essence, extraction, imbuement | Not started | — | — |
| §6 Item identity / provenance | Legacy only | Items in the pilots are recipe ids (for example `sword_frostbite`) without identity, maker's mark or history. | — |
| §6 Visible magic on equipment | **Implemented (pilot scope)** | Seven element auras: fire, frost, lightning, poison, holy, cursed, arcane. Each has glow voxels in the item mesh, a shadowless light and particles. They appear on carried items and on relic stands, are stronger at night, and turn off with distance. The element list is illustrative, not the essence categories. | `PILOT_002.md` §4, shots 09–14 |
| §7 Undead hirelings, expeditions | Not started | — | — |
| §8 Mythical powers | Not started | — | — |
| §9 Order, nemeses, victory | Not started | — | — |
| §10 Detailed voxel direction | **Implemented (pilot scope)** | Recipe-driven voxelisation at 1/48–1/10 m with baked AO and bevels. Threaded, disk-cached baking (`VoxBake`). | `ASSESSMENT.md`, `PILOT_002.md` |
| §10 Diorama presentation, UI in the deadspace | **Implemented (pilot scope)** | Cut terrain block with soil strata on a plinth. Framed off-centre beside a parchment context panel, with vignette and tilt-shift. One rectangular block (46 × 44 m), not yet "square dioramas". | shots 01–02 |
| §10 Overview: exteriors and roofs only; outdoor people visible | **Implemented (pilot scope)** | Overview and street tiers by camera distance. All buildings closed and roofed. People and outdoor props stay visible at reduced detail. | `PILOT_002.md` §3 |
| §10 Only the selected building's interior; Escape deselects | **Implemented (pilot scope)** | Click or zoom in to open one building. Its roof lifts, the camera-side walls cut away, and the interior is built and lit on demand. Esc or zooming out frees it. Other buildings never build interiors. | `PILOT_002.md` §2 |
| §10 Measured LOD thresholds | **Implemented (pilot scope)** | LOD distances for buildings, props, people, auras and lights, chosen from triangle counts and image comparison. | `PILOT_002.md` §1, `docs/bench/` |
| §10 Cull interior geometry, lights, shadows, effects | **Implemented (pilot scope)** | Unselected interiors do not exist as nodes. Interior shadow policy (only the main fire casts shadows). Shadow proxies. Distance culling of auras, lamps and clutter. | `PILOT_002.md` §8 |
| §10 Benchmarks (population, day/night, zoom, selection) | **Partial** | Five scenarios measured for: triangles, draw calls, memory, CPU sim time and software-rendered frame times. **No GPU measurements** (the container has no GPU). | `docs/bench/`, `PILOT_002.md` §8 |
| §10 Genuinely dark night with warm pools | **Implemented (pilot scope)** | Cold, dim ambient light and a weak moon. Warm windows, street lamps, forge, lanterns. Day ↔ night toggle; no time-of-day cycle. | shots 02, 04, 06, 07 |
| §10 Orange forge vs purple Underforge contrast | **Partial** | The orange forge exists. No Underforge. | — |
| §10 Functional town (shops, inn, card house, brothel, docks, animal handlers) | Not started | The Pilot 002 buildings (tavern, miller, weaver, reeve, chandler, barn, cooper) are decorative placeholders. They have not been reconciled with the legacy town. | `src/village/village_data.gd` |
| §10 Ink & Parchment / Gothic Noir UI | **Pilot** | Parchment panels with legacy fonts and palette tokens (OFL fonts copied from DNDBlacksmith). | `ASSET_LICENSING.md` |
| §11 Simulation / presentation separation | **Pilot** | The pilot sims (`src/core/sim.gd`, `src/village/village_sim.gd`) are separate from the views (`people_view.gd`, `diorama.gd`). There is no persistent state model and no event bus. | — |

## 3. Known observations (not verified, not fixed)

These come from the constitution §10 (owner playtest). They have **not been reproduced or fixed**. The candidate causes below are only hypotheses from reading the code.

| Observation | Candidate cause (unverified) | Status |
|---|---|---|
| Characters intermittently glide instead of walking | Beyond 24 m (`PeopleView.char_lod`), people are drawn as one merged rest-pose mesh that moves without animation (by design for LOD). Close to the 24 m threshold, swapping to the rig on demand can lag. Inside buildings, villagers teleport to their spots. | Open |
| Z-fighting on interior floors | The interior floor layer (built at 1/24 m when a building is opened) may be coplanar with the shell's floor or the terrain top. | Open |

## 4. Technical facts worth knowing

- **Engine:** Godot 4.7.2, Forward+.
- **Voxel meshing:** face culling, with no greedy meshing. Colour noise is baked per voxel, so flat surfaces are as expensive as rough ones.
- **Baking:** the first start bakes the voxel meshes in about 63 s (4 cores); later starts take 12–14 s from a cache of about 120 MB in `user://voxcache`.
- **Measured budget (software renderer, 1280 × 720):**
  - village overview: about 3.9 M triangles and 181 draw calls;
  - opened smithy at night: about 10 M triangles and 820–860 draw calls;
  - 3 × 3 settlement overview: 22 M triangles, so a coarser tier is needed.
- **Windows build:** exported in the container but **never run on Windows or a real GPU.**

## 5. Legacy systems not yet ported

Every gameplay system lives in DNDBlacksmith (Godot 4.3, 2D). For which are compatible with the constitution, which need adaptation and which are obsolete, see [`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md) §3 and §8.
