# Ember & Ash (EmberAsh3D): implementation status

**As of:** 9 December 2026, Operation 004 "Performance First" (technical; on top of Operation 003 "Beneath the Surface")
**Design baseline:** [`GAME_DESIGN.md`](GAME_DESIGN.md) v0.2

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

The repository holds two visual and technical pilots and one presentation demo (Operation 003) in one Godot 4.7 project, and one Windows build (`dist/EmberAsh3D_ArtOfAsh_windows.zip`). The main scene is now the Operation 003 town (`src/town/town_main.tscn`); Pilot 002 starts with `-- --pilot002`, Pilot 001 with `-- --pilot001`.

| Work | Purpose | Main code | Write-up |
|---|---|---|---|
| **Pilot 001: The Art of Ash** | One blacksmith workshop rendered in two directions, stylized 3D (A) and detailed voxel (B), to choose a visual direction. | `src/main/`, `src/core/`, `src/recipes/`, `src/style3d/`, `src/voxel/` | [`ASSESSMENT.md`](ASSESSMENT.md) |
| **Pilot 002: voxel village** | The voxel village "Ashford". Tests zoom LOD, single-building interior reveal, night lighting, magic auras, diorama presentation and performance. | `src/village/`, `src/voxel/vox_bake.gd`, `src/recipes/buildings.gd`, `src/recipes/village_props.gd` | [`PILOT_002.md`](PILOT_002.md) |
| **Operation 004: Performance First** | Technical pass on Operation 003: one active district, staged asynchronous loading with a loading indicator, a compact threaded mesh pipeline with bounded caches, a developer performance overlay, measurements. No gameplay, no new content. | `src/voxel/vox_bake.gd`, `voxel_mesher.gd`, `src/town/district.gd`, `town_main.gd` | [`OPERATION_004.md`](OPERATION_004.md) |
| **Operation 003: Beneath the Surface** | The market town as four square district dioramas with 19 furnished establishments, multi-storey floor selection, Brannoc's smithy, the pond entrance and the Underforge as a separate diorama, both protagonist forms, autumn and night, ambience. Presentation and demo behaviour only. | `src/town/`, `src/town/demo/`, `src/recipes/town_buildings.gd`, `furnishings.gd`, `underforge_props.gd`, `forms.gd`, `src/core/char_frames.gd` | [`OPERATION_003.md`](OPERATION_003.md), [`TOWN_INVENTORY.md`](TOWN_INVENTORY.md) |

**No Ember & Ash gameplay system exists in this repository.** In particular, none of the following exist here:

- crafting, the economy or items with identity;
- NPC memory, adventurers, expeditions, undead creation or a party;
- secrecy, suspicion, detection, essence, prisoner management or the Order nemeses;
- population lifecycle;
- a save game.

The "life" in all three is presentation: the pilots' small walking loop, and in Operation 003 a demo layer (`src/town/demo/`) that moves people between fixed places and lets the viewer change Brannoc's form and realm without any rule. Operation 003 does have an authoritative world-state object (`TownWorld`) that the presentation only reads; it is a demo state, not a persistent game state.

## 2. Status against the constitution

| Constitution section | Status | What exists | Evidence |
|---|---|---|---|
| §1 Premise (necro-smith, Order vs Chaos) | Not started | Nothing beyond the two visual forms of the protagonist (below). | — |
| §1 Brannoc Ironhand, public identity | **Pilot** | Older, bearded human smith at the smithy anvil, voxel character with his own look. | `screenshots/op003/15–16` |
| §2 Pillars | Not started (except the visual parts of §4 and §10) | — | — |
| §3 Two forms | **Pilot (demo only)** | Human Brannoc and the Necro-smith (skeletal, dark robes, restrained purple). F (or the button) swaps the form at once, anywhere: a demo control with no rule, cooldown or restriction. | shots 16–17, 23 |
| §3 Opposing inner voices | **Pilot (demo only)** | Text lines in a parchment box: the necromancer speaks while Brannoc is human, Brannoc while undead, now and then and when trying to open a private house. Placeholder lines; no backstory, no voice audio. | `src/town/demo/town_cast.gd` |
| §3 Secrecy, suspicion, detection | Not started | Excluded by the Operation 003 brief. | — |
| §4 Public smithy | **Pilot** | Modest two-storey Ironhand Forge: orange forge, anvil, quench, grindstone, tool wall, customer counter, rack, clutter; Brannoc's quarters upstairs. | shots 15, 18 |
| §4 Sealed door | **Pilot** | Old door in the smithy's back wall, bricked, barred, chained and padlocked on the smithy side; a restrained purple seal on the dungeon side. Not an entrance. | shots 15, 26 |
| §4 Pond entrance and passage | **Pilot** | Pond west of the smithy with reeds and a thicket over an earth opening; an ancient stone passage runs down to the Underforge. Clicking the thicket (or G) goes below; no detection. | shots 19, 22 |
| §4 Underforge, purple furnace, four cells, accommodation | **Pilot (placeholder layout)** | Separate diorama under Ironhand Lane: the old sanctuary (study), the enclosed purple furnace directly beneath the forge, exactly four cells (three with bound captives in a fixed kneeling pose), servants' niches with four skeletal servants, an unfinished gallery. Layout is a working model. No prisoner management, no stronghold. | shots 22–26, `TOWN_INVENTORY.md` |
| §5 Circle of Life (populations, feedback loop, conservation) | Not started | Excluded by the brief. | — |
| §5.3 World continues when not rendered | **Pilot** | `TownWorld` holds every person's realm, district, building, floor, position and activity, and the demo moves them whether or not they are drawn. Drawing reads it and never writes it. | `src/town/town_world.gd`, `town_people.gd` |
| §6 Crafting, essence, extraction, imbuement | Not started | — | — |
| §6 Item identity / provenance | Legacy only | Items are recipe ids without identity, maker's mark or history. | — |
| §6 Visible magic on equipment | **Implemented (pilot scope)** | Pilot 002's seven element auras (illustrative, not the essence categories). Not used in the town. | `PILOT_002.md` §4 |
| §7 Undead hirelings, expeditions, party | Not started | The four Underforge servants are scenery with idle poses. | — |
| §8 Mythical powers | Not started | — | — |
| §9 Order, nemeses, victory | Not started | — | — |
| §10 Detailed voxel direction | **Implemented (pilot scope)** | Recipe-driven voxelisation at 1/48–1/5 m with baked AO and bevels. Threaded, disk-cached baking (`VoxBake`). | `ASSESSMENT.md`, `PILOT_002.md`, `OPERATION_003.md` |
| §10 Town as adjacent square district dioramas, autumn | **Implemented (pilot scope)** | Four 48 × 48 m dioramas (Market Cross, Lantern Row, Ironhand Lane, The Harbour), laid out edge to edge; roads leave every outer edge. Autumn palette, fallen leaves, autumn trees, harvest props. District map, 1–4 keys, edge panning. Since Operation 004 one diorama is shown at a time and travel is a short fade (0.15 s out, 0.2 s in). | shots 01–05 |
| §10 Only the viewed district fully rendered | **Implemented (pilot scope)** | Operation 004: only the viewed district exists as nodes; the others (and the Underforge while on the surface) are freed, hidden and not processed, their meshes kept in bounded caches. Loaded in six stages (ground, buildings, landmarks, townsfolk, details, close-up detail) on worker threads, navigable after the first three, with a progress indicator under the map. A load can be cancelled by another travel. | `OPERATION_004.md` §3, `docs/bench/op004_*.md` |
| §10 Overview: exteriors and roofs only; outdoor people visible | **Implemented (pilot scope)** | As Pilot 002, per district. Outdoor people at LOD1 (flipbook) beyond 22 m. | shots 01–05 |
| §10 Only the selected building's interior; Escape deselects | **Implemented (pilot scope)** | One accessible building opens at a time; Esc steps back (floor → building → district overview; Underforge → surface). Private houses stay closed (hover text, inner voice). | shots 06–18 |
| §10 Multi-storey buildings, only the active floor rendered | **Implemented (pilot scope)** | Contextual floor selector (buttons, PgUp/PgDn). Only the active floor's interior, lights and people exist; floors above are hidden but keep casting shadow; floors below show their shell. | shots 06–07, 18 |
| §10 Underground as a separate diorama | **Implemented (pilot scope)** | The Underforge is its own scene branch, built when the view goes below and freed on the way up; while it is shown the surface district is freed. Verified by node counts (Operation 004 §3.7). | shots 22–26, `OPERATION_004.md` §3.7 |
| §10 Functional town (shops, inn with rooms, card house, two brothels, docks, animal handlers) | **Pilot (presentation only)** | 19 establishments with recognisable exteriors and furnished interiors, 14 private houses exterior only. Two separate brothels of different class, non-explicit. Harbour with quays, cog, crane, warehouse, menagerie, paddock, pens. No services or mechanics. | `TOWN_INVENTORY.md`, shots 04, 06–14 |
| §10 Measured LOD thresholds | **Implemented (pilot scope)** | Pilot 002 thresholds reused (buildings 1/16 m within 40 m, 1/10 m beyond; props within 24 m). Operation 003's 1/5 m tier for neighbouring districts was removed with the neighbours in Operation 004. | `OPERATION_003.md` §5, `OPERATION_004.md` §3.1 |
| §10 Cull interior geometry, lights, shadows, effects | **Implemented (pilot scope)** | As Pilot 002, per floor; Underforge lights exist only below ground. | `OPERATION_003.md` §3 |
| §10 Benchmarks | **Partial** | Operation 004: main-thread frame times (max, p95, median, spikes) for start-up, first and return visits, rapid switching, interiors and floors, day/night, Surface/Underforge, a soak of repeated transitions, cold vs cached loads, population sizes (`--crowd`); per-view triangles, draw calls and video memory on the software renderer; an F3 developer overlay. **No GPU measurements** (the container has no GPU). | `docs/bench/op004_*.md`, `OPERATION_004.md` §4 |
| §10 Genuinely dark night with warm pools | **Implemented (pilot scope)** | Dark night with lamps, windows, forge, lanterns, emissive materials. Day ↔ night toggle (N); no time-of-day cycle. | shots 20–21 |
| §10 Orange forge vs purple Underforge contrast | **Implemented (pilot scope)** | Warm orange forge above, restrained purple furnace, seal and braziers below; mostly emissive. | shots 15, 22–23 |
| §10 Ink & Parchment / Gothic Noir UI in the deadspace | **Pilot** | District map, building identification on hover, context panel (establishment, keeper, floor, people present), floor selector, Underforge button, back/Esc, demo buttons, inner-voice box; darker panel tint below ground. | all shots |
| §10 Ambient spatial audio | **Pilot** | District beds (day/night), positional loops (smithy, inn, pond, fountain, quays, furnace, seal), occasional animal calls; only the viewed district or the Underforge plays. Legacy project-owned synthesised audio plus two newly synthesised loops. No paid services. | `ASSET_LICENSING.md` |
| §11 Simulation / presentation separation | **Pilot** | Three layers: `TownWorld` (authoritative state), `TownDemo` (temporary demo behaviour, writes the state), presentation (reads it). View state (district, building, floor, realm) lives only in `TownMain`. No persistent state model or event bus yet. | `OPERATION_003.md` §2 |

## 3. Playtest observations (constitution §10): fixed in Operation 003

Both were reproduced, their causes found and fixed at the cause. Details and measurements in [`OPERATION_003.md`](OPERATION_003.md) §4.

| Observation | Causes found | Fix | Evidence | Status |
|---|---|---|---|---|
| Characters intermittently glide instead of walking | (1) Beyond the LOD distance a person was one static rest-pose mesh slid along the ground: no leg movement at all. (2) Near, the planted foot slid: the thigh swing was a sine, so the planted foot moved back slowly at heel strike and toe-off and fast mid-stance; the stride constant (1.45 hip heights, all builds) was about 16% short of the skeleton's real stride; the pose blend (9/s) lagged and shrank the swing. | (1) LOD1 is a flipbook of baked walk frames picked from the walk phase (`CharFrames`). (2) `Anim.leg_angle`: the stance half moves the ankle back at a constant rate; `Sim.stride_len(dims)` measures the stride on each body's skeleton; walk blend 30/s. Applied to Pilots 001/002 and the town. | `tools/test_gait.gd`: planted-foot slip, average build, from 0.63 of body speed to 0.035 | **Fixed** |
| Z-fighting on interior floors | Pilot 002's floors (planks, flags) had their top at y = 0, the same plane as the terrain's top layer, which ran on under every building. | Pilot 002: the terrain's top layer is no longer generated inside a building footprint. Town: floors are raised 1/12 m above the street, upper slabs are separate geometry with their own height. | Screenshots of every interior (`screenshots/op003/06–18`); no flicker when orbiting in the capture runs | **Fixed** |

## 4. Technical facts worth knowing

- **Engine:** Godot 4.7.2, Forward+.
- **Voxel meshing:** face culling, with no greedy meshing. Colour noise is baked per voxel, so flat surfaces are as expensive as rough ones.
- **Baking (VoxBake v4, Operation 004):**
  - Compact vertex: 20 bytes, colour, AO and face data in two RGBA8 attributes.
  - Disk cache `user://voxcache/*.vxm` (zstd), read and uploaded on worker threads. The whole town is 332 MB.
  - Memory: a strong LRU of 768 MB (about the active district plus one more) over a weak map of meshes in use.
  - Disk: capped at 1.5 GB, older formats purged.
  - First start: the first district is shown after about 6 s (4 cores); everything else is voxelised in the background on one low-priority worker. Later starts show the first view in about 1.5 s.
  - District loads: view after 0.2–0.4 s from disk, 0.01 s from memory.
- **Measured budget (software renderer, 1280 × 720):** Operation 004 (`OPERATION_004.md` §4.3, `docs/bench/op004_software.md`):
  - district overviews 2.5–3.8 M triangles and 140–175 draw calls (one district only), 25–50% faster than Operation 003;
  - the busiest view (inn taproom, night) 6.4 M and 488;
  - video memory at most about 1.18 GB, flat once the mesh cache is full.

  Earlier:
  - Pilot 002 village overview: about 3.9 M triangles and 181 draw calls; opened smithy at night: about 10 M triangles and 820–860 draw calls;
  - Operation 003 town: district overviews 5.1–6.3 M triangles and 267–318 draw calls; the busiest view (inn taproom, night) 7.5 M and 500; the Underforge 3–4 M; video memory 1.2–1.6 GB. Details in `docs/bench/op003_software.md`.
- **Windows build:** exported in the container but **never run on Windows or a real GPU.**
- **Developer performance overlay** (F3, saved; off by default): FPS and frame time, draw calls, triangles, video and static memory, nodes, people drawn, the last district load and its time to view, mesh cache statistics, background bake progress.
- **Keyboard-only test mode** (development and playtesting tooling, not a game option; `docs/KEYBOARD_TEST_MODE.md`): a persistent setting (`user://settings.cfg`) in a new Esc pause / settings panel. Arrow look with adjustable sensitivity, F / Q as primary / secondary action at the camera's aim point, Tab / Enter on the interface, no mouse dependency. Full in Operation 003; lighter in the pilots. Verified by `tools/test_keyboard.gd` (37 checks, key events only, headless; the town runs in a 1280 × 720 sub-viewport so screen-space picking is real) and by screenshots under the software renderer; the pilots' part is compile-checked only. Not tried on Shadow PC or in a browser stream.

## 5. Legacy systems not yet ported

Every gameplay system lives in DNDBlacksmith (Godot 4.3, 2D). For which are compatible with the constitution, which need adaptation and which are obsolete, see [`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md) §3 and §8.
