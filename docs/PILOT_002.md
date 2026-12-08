# Ember & Ash — Voxel Visual Pilot 002

> **Pilot record (December 2026).** The Game Design Constitution ([`GAME_DESIGN.md`](GAME_DESIGN.md)) now governs. Current status is tracked in [`IMPLEMENTATION_STATUS.md`](IMPLEMENTATION_STATUS.md). Read this document with these points in mind:
>
> - **The village content is placeholder, not canon.** The name "Ashford", its buildings (tavern, miller, weaver, reeve, chandler, barn, cooper) and its cast (watch, priest, hedge-wizard, stranger) were invented for the pilot. The town is to be built from the legacy venues (constitution §10). The smithy has no sealed door, pond tunnel or Underforge yet (§4).
> - **The seven aura elements and the named relics are illustrative.** Essence categories are an open decision (§6).
> - **The rendering rules demonstrated here match constitution §10**: overview exteriors only, the selected interior only, measured LOD, a dark night, and simulation independent of visibility.
> - **§10.5 "gameplay staying in Ember & Ash's own systems" is superseded.** Legacy systems must be reconciled with the new premise before porting ([`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md)).

**The village of Ashford:** a voxel diorama of a small medieval village built around
Pilot 001's blacksmith workshop. It tests the rendering strategy a voxel Ember & Ash
would need:

- zoom-dependent detail;
- one opened building at a time;
- a much darker night;
- magical item effects;
- a diorama presentation with the interface in the deadspace.

It also measures what all of this costs.

> This is a visual and technical pilot, not a production migration. No Ember & Ash
> gameplay system is migrated. The villagers' "life" is a small, presentation-only loop
> (walk, linger, go indoors, go home at night), like Pilot 001's workshop loop, which is
> reused unchanged.

Screenshots are in [`../screenshots/pilot002/`](../screenshots/pilot002/). Raw
measurements are in [`bench/`](bench/).

## Status at a glance

| Area | Implemented | Partial | Only proposed |
|---|---|---|---|
| Zoom tiers (overview / lanes / building) | ✔ camera-distance tiers, auto-enter on zoom-in, auto-leave on zoom-out, Esc | | |
| LOD | ✔ buildings 1/16 → 1/10 m; props native → 1/10 m; trees → 1/7 m; people rig → one-mesh figure; clutter culled beyond 60 m; aura particles under 26 m, aura lights under 34 m | Thresholds measured on one view set at 720p (see below) | Greedy meshing / shader-side colour noise (the next big triangle saving) |
| Shadow proxies | ✔ sun shadows from the coarse 1/10 m shells, not from what the camera sees | | Character shadow proxies |
| Interior visibility rules | ✔ only the selected building's interior exists; Esc or zooming out frees it | | |
| Roof / cutaway | ✔ roof lifts away and keeps casting its shadow; camera-facing walls cut to a stub | | Animated wall fade; multi-storey floors |
| Simulation independent of rendering | ✔ villagers inside unselected buildings keep their activity, pose and timers | | |
| Magical auras (7 elements) | ✔ glow voxels in the item, shadowless light, particles; on held items and relic stands | Lightning arcs are simple line segments | Per-item custom effects, trails on swings |
| Darker night | ✔ dim cold ambient (0.10), moon for silhouettes only, warm window, lamp, forge and lantern pools | | Time-of-day cycle (only day ↔ night blend now) |
| Diorama presentation | ✔ cut block with soil strata on a plinth, dark display room, framed off-centre beside the context panel, vignette, tilt-shift | | Plinth label / title card art, seasonal blocks |
| Performance investigation | ✔ 5 scenarios, overview vs selected, day vs night, 10 feature toggles, LOD image comparison | Measured on a software renderer (no GPU in the build container): relative numbers only | GPU profiling on target hardware |
| Disk cache of baked meshes | ✔ first start voxelises (threaded), later starts load | | Shipping a pre-baked cache with the build |

## Running

- **Windows:** `dist/EmberAsh3D_ArtOfAsh_windows.zip` contains one exe. Pilot 002 is now the
  default scene. Pilot 001's two-direction workshop is still inside the same exe; start it
  with `EmberAsh3D_ArtOfAsh.exe -- --pilot001`.
- **First start:** the first start voxelises every mesh on all CPU cores and writes them to
  `%APPDATA%\Godot\app_userdata\Ember & Ash - The Art of Ash\voxcache`. Later starts load
  them (see *Start-up* below). Deleting that folder forces a re-bake.
- **Options** (after `--`):
  - `--scenario=workshop|small|village|settlement|stress`
  - `--night`
  - `--select=smithy|tavern|miller|weaver|reeve|chandler|barn|cooper`
  - `--no-ui`
  - `--no-tilt`
  - `--cold`: ignore the disk cache

| Input | Action |
|---|---|
| Click a building | open it (only one at a time) |
| **Esc** | close it and return to the overview |
| Mouse wheel / **Z** **X** | zoom; zooming in close on a building opens it, zooming back out closes it |
| Right-drag / **Q** **E** | turn and tilt |
| Middle-drag / **W** **A** **S** **D** | pan |
| Click a person | show who they are and what they carry (enchantments in their element's colour) |
| **N** | day ↔ night |
| **T** | tilt-shift on or off |
| **H** | hide the interface |
| **R** | reset to the overview |
| **Space** | pause life |
| **F12** | screenshot |

## 1. Zoom-dependent rendering

There are three presentation tiers, chosen by camera distance from the focus:

| Tier | Camera | What is drawn |
|---|---|---|
| **Overview** | ≥ 34 m (default 74 m) | the whole block; every roof on; buildings at 1/10 m voxels; props at 1/10 m; people as one-mesh figures; clutter beyond 60 m not drawn; no aura particles; no interiors |
| **Lanes** | < 34 m | buildings within 40 m at 1/16 m; props within 24 m at full detail (1/24–1/40 m); people within 24 m as full animated rigs (1/48 m) with aura particles |
| **Building** | one building selected | that building's 1/24 m shell, interior, lights, haze and people; everything else as in the lanes tier |

- Zooming closer than 10 m onto a building opens it.
- Zooming out past 30 m while a building is open closes it.
- Clicking a building opens it from any tier.

**How each LOD swaps:**

- **Buildings and props** swap with `GeometryInstance3D.visibility_range`, with a 2 m
  hysteresis margin. The renderer culls them, so it costs no script time.
- **People** swap in script, with 3 m of hysteresis. The full rig (16 bones, animated) is
  created from cached meshes when someone comes within 24 m, and freed when they leave.
- **Aura particles and lights** use visibility ranges and distance fade.
- **Lamp, window and lantern lights** fade out beyond 50–70 m.

**How the thresholds were chosen (measured, not assumed).** `tools/bench_village.gd
--lodtest` renders the same view twice at each camera distance, once with the fine LOD
forced and once with the coarse LOD forced. It compares the two images and records the
triangles drawn (1280×720, tilt-shift off). The changed-pixel column counts pixels whose RGB
difference exceeds 12%.

| Distance | Buildings 1/16 → 1/10: changed px | Props: changed px | People: changed px |
|---|---|---|---|
| 10 m | 29.9% | 9.0% | 2.3% |
| 15 m | 19.9% | 5.6% | 1.1% |
| 20 m | 21.3% | 3.1% | 0.70% |
| 25 m | 19.2% | **1.9%** | **0.46%** |
| 30 m | 16.4% | 3.1% | 0.32% |
| 40 m | **10.1%** | 4.2% | 0.21% |
| 55 m | 4.8% | 2.4% | — |
| 75 m | 2.6% | 1.0% | — |

**Reading:**

- **Buildings.** The building difference falls steeply between 30 and 55 m. At 25 m the
  coarse shell is plainly cruder. The first pass used 1/8 m voxels: timber braces
  stair-step and thatch turns to blocks even at 55 m (`bench/lod_first_pass/`). So the far
  LOD became 1/10 m, with the swap at **40 m**.
- **Pixel arithmetic.** At 1080p and 38° FOV, one metre at 40 m is ~39 px. A 1/10 m voxel
  is ~4 px there, and ~2 px at the 74 m overview. The 1/16 m near voxel is ~2.4 px at 40 m.
- **Props** stop changing visibly at about **24 m**.
- **People.** The rig and the one-mesh figure differ by under 0.5% of pixels from 24 m. The
  difference is pose (a walking figure versus a standing one), not shape, so **24 m** is
  where the rig is needed.

**What the LOD saves** (village scenario, night, triangles drawn including shadow passes):

| View | LOD on | LOD off (finest everywhere) |
|---|---|---|
| Overview | **3.9 M** tris, 181 draws, 1.9 s/frame* | 7.7 M tris, 736 draws, 4.4 s/frame* |
| Lanes | 6.0 M tris | 6.2 M tris (most of the view is within the near distances) |

\* Frame times are from a software Vulkan renderer (lavapipe, 4 CPU cores, no GPU), so only
the ratios mean anything; see §8.

Triangle budgets per building (the smithy, 10 × 8 m):

| Part | 1/24 (opened) | 1/16 (near) | 1/10 (far / shadow) |
|---|---|---|---|
| Walls | ~290 k | 193 k | 81 k |
| Roof | not drawn when open | 244 k | 94 k |

The interior of each building is built only when the building is selected.

## 2. Building selection and interior reveal

**Rules:**

1. Only the selected building's interior exists in the scene. In overview and lanes,
   every building is a closed, roofed shell. The scene tree holds no furniture, no
   interior lights and no interior effects for it. The smithy is the one exception: its
   workshop (Pilot 001) stays built because its people work there all day, but it is
   hidden, so it is not drawn.
2. Selecting builds the interior: a 1/24 m shell, a floor, furniture, relic stands with
   their auras, a hearth fire, interior lights, and a haze volume fitted to the room. The
   work runs on worker threads through `VoxBake`, and the near-LOD wall stub is shown in
   the meantime. Meshes are cached in memory and on disk, so a second open is instant
   (measured: 9 ms to reopen the smithy).
3. **Esc**, zooming out, or opening another building frees the interior. The cached meshes
   stay.
4. The simulation never asks what is drawn. `VillageSim` moves villagers into buildings
   (they take a spot, an activity and a duration), keeps their timers and poses, and lets
   them out again. `PeopleView` draws a person indoors only while their building is open.
   The smithy's Pilot 001 `Sim` runs as before, and its people are drawn when they step
   into the street or when the smithy is open.

**Roof and cutaway:**

- On selection, the roof lifts and shrinks away (0.4 s).
- The roof then keeps casting its shadow from where it belongs, so the room is still lit
  only through windows and the door, as in Pilot 001.
- The walls facing the camera are cut down to a knee-high stub, judged per side against the
  camera direction every frame. They keep casting shadows, so the light does not change as
  you turn. The other walls stay full height.
- The smithy's roof beams become shadow-only from above, as in Pilot 001.

**Where it lives:** `src/village/building.gd` (states, LOD, cutaway, interior lifecycle);
`src/village/village_main.gd` (selection, zoom-driven enter and leave, Esc, click picking
on projected building hulls).

## 3. Overview mode

- The whole block on its plinth fills the left of the screen, with every roof on.
- Life is still visible: villagers walk the lanes as one-mesh figures that turn with their
  path and bob as they walk.
- At night the overview reads through light alone: lit windows, lamp pools, the
  watchman's lantern moving between the lamp posts, and enchanted items as coloured
  specks.
- What overview drops:
  - interiors;
  - animated rigs;
  - aura particles;
  - small clutter beyond 60 m (barrels, crates, benches and the like);
  - fine-voxel props and buildings.
- 181 draw calls for the whole village.

## 4. Magic effects

Every enchanted item carries three cheap layers, each with its own distance rule:

1. **Glow voxels in the item itself** (`Equipment._ench_parts`). These are always drawn, even
   in the overview, at no extra cost: a strip along the blade edge, the axe bit, a ring on
   the mace, a band on the hammer, the staff head.
2. **One small shadowless light** in the element's colour. It fades out beyond 34 m. It is
   faint by day and makes a coloured pool at night.
3. **Particles** (`src/village/aura.gd`), drawn only within 26 m:

| Element | Look |
|---|---|
| Fire | rising embers, flickering light |
| Frost | slow falling pale motes and a cold mist |
| Lightning | rare, brief arcs (0.12–0.3 s, every 0.7–2.6 s) with a light flash and a few sparks |
| Poison | green wisps and drips |
| Holy | soft gold motes and a faint halo |
| Cursed | dark violet smoke and motes |
| Arcane | blue motes and a slow ring of six rune cubes |

**Where magic is in the scene:**

- The smithy's adventurers carry Frostbite (Sigrun), Cinderbite (Varn), Stormcaller (Borin)
  and Adder's Kiss (Pip). Elowen keeps her arcane staff.
- Villagers: Sister Aldis carries the holy Dawnbringer mace, Old Corwin an arcane staff,
  and the hooded stranger the cursed Hollow Oath.
- Relic stands display the Dawnbringer and the Hollow Oath in the smithy, and Frostbite in
  the tavern.
- The auras follow the hand bone through every animation. A loadout change in the smithy
  (trying weapons at the rack) swaps the aura.
- Measured cost: all aura particles in the lanes view, at night, cost 2.4% of the triangles
  drawn (6.0 M → 5.8 M with particles off) and no measurable frame time.

## 5. Night lighting

Night is a different lighting setup, not day with a blue tint:

| | Day | Night |
|---|---|---|
| Ambient | warm, 0.50 | cold, **0.10** |
| Sun / moon | warm sun, 3.1 | pale moon, 0.42 (edges and silhouettes) |
| Background (the display room) | dim umber | near-black |
| Lamp posts (6), window spill (up to 3 per lit house), watchman's lantern | off | warm, flickering, shadowless, distance-faded |
| Window glass, lamp glass, forge coals | dull | emissive (global `lamp_glow`) |
| Glow (bloom) | 0.45 | 1.0 |

**Cost rules:**

- Outdoors, only the sun or moon casts shadows.
- Every street, window, lantern and aura light is shadowless and fades with distance.
- Shadowed point lights exist only inside the selected building, and only its main fire
  casts shadows (dual paraboloid).
- Measured in the opened smithy at night:
  - every interior light shadowed with cube maps: 28.8 M triangles, 1634 draws, 4.1 s;
  - the policy above: **9.9 M** triangles, 859 draws, 2.9 s;
  - the forge's shadows carry the room.

## 6. Diorama presentation

- **The world.** The village stands on a cut block of countryside: grass, dirt lanes with
  wheel ruts, and a cobbled square on top. The cut faces show topsoil, clay, stones and rock,
  and the hand-cut edge is slightly ragged. A dark wooden plinth with a brass plate sits
  underneath. It reads as a crafted miniature without bright colours or toy proportions.
  Materials stay muted and earthy (lime-washed plaster, dark timber, thatch, slate,
  shingle).
- **The display room.** The block sits in a dim room (day) or a black one (night). That
  deadspace is where the interface lives:
  - a title plate top left, with the current mode;
  - a parchment context panel on the right (the village, the opened building with who is
    inside and what they are doing, or a clicked person with their kit and enchantments);
  - the controls bottom left.
- **Framing.** The camera's horizontal offset shifts the subject into the free space left
  of the panel, so the village or the opened building is never under the panel. A vignette
  (stronger at night) and the Pilot 001 tilt-shift keep the miniature feeling without
  shrinking the world into a toy.
- **Opened building.** The view frames the room from above, and the rest of the village
  stays visible around it. The panel switches to the building's description and occupants.

## 7. Implementation map

| File | What |
|---|---|
| `src/voxel/vox_bake.gd` | threaded voxelise + mesh, memory and disk cache, custom grid jobs |
| `src/recipes/buildings.gd` | timber-frame shells: walls, gable roofs (thatch, slate, shingle), chimneys, floors |
| `src/recipes/village_props.gd` | well, stalls, cart, fences, trees, bushes, hay, benches, signposts, troughs, gardens, beds, hearths, tables, bar, chests, relic stands |
| `src/recipes/equipment.gd` | enchantment glow parts, element table, aura spans |
| `src/village/village_data.gd` | the village layout, interiors, people spots, Pilot 002 kits |
| `src/village/terrain.gd` | the diorama block (1/4 m voxel grid with strata) and plinth |
| `src/village/building.gd` | one building: LODs, shadow proxies, spill lights, select / open / cutaway / free |
| `src/village/village.gd` | builds everything through VoxBake; props with LOD; lamps; the smithy (Pilot 001 `Diorama` in village mode) |
| `src/village/village_sim.gd` | villager life (A* lanes, places, going indoors, night routine) |
| `src/village/people_view.gd` | people LOD, indoor visibility rule, held-item auras, lantern |
| `src/village/aura.gd` | the seven element effects |
| `src/village/village_lighting.gd` | day / night, interior haze for the selected building, light flicker |
| `src/village/village_hud.gd` | diorama interface |
| `src/village/village_main.gd` | tiers, selection, input, scenarios |
| `tools/bench_village.gd`, `tools/capture_village.gd` | measurements and stills |

**Reused from Pilot 001 unchanged:** `Sim`, `Anim`, `Rig`, `Body`, the props and equipment
recipes, `Voxelizer`, the voxel shader, `CameraRig` (now with per-scene limits), and the
`Hud` kit.

## 8. Performance findings

**Setup and caveat.** The build container has no GPU. Every frame was rendered by lavapipe
(Mesa's software Vulkan) on 4 CPU cores at 1280×720, so absolute frame times are 1–4 s and
mean nothing for a real GPU. The GPU-independent figures are valid:

- triangles and draw calls submitted;
- memory;
- CPU costs of the simulation and building;
- the ratios between cases.

The frame time on lavapipe scales with triangles and pixels shaded, so the ratios are a
fair guide to relative GPU load. Profiling on the target GPU is the first item of the next
step.

Cells: triangles drawn (incl. shadow passes) / draw calls / frame time on lavapipe.

| Scenario | Buildings | People | Ready (warm cache) | Overview, night | Lanes, night | Smithy opened, night | Sim ms/tick | Video mem |
|---|---|---|---|---|---|---|---|---|
| Single workshop | 1 (7 hidden) | 8 | 13.3 s | — | — | 8.2 M / 739 / 2.4 s | 0.17 | 1094 MB |
| Small village (6 villagers) | 8 | 14 | 12.2 s | 3.9 M / 165 / 1.9 s | 5.4 M / 358 / 2.0 s | 9.8 M / 798 / 2.8 s | 0.26 | 1110 MB |
| Populated village (14 villagers) | 8 | 22 | 20.5 s | 3.9 M / 181 / 2.2 s | 5.7 M / 686 / 2.3 s | 9.8 M / 816 / 2.8 s | 0.29 | 1155 MB |
| Larger settlement (3 × 3 blocks) | 72 | 134 | 37.7 s | 22.1 M / 518 / 6.8 s | 9.5 M / 684 / 2.7 s | 14.4 M / 944 / 3.2 s | 1.75 | 1126 MB |
| Stress (5 × 5 blocks) | 200 | 408 | 33.9 s | 28.2 M / 519 / 7.5 s | 9.6 M / 789 / 2.9 s | 14.6 M / 1064 / 3.7 s | 5.69 | 1126 MB |

Notes:

- "Ready" is with a warm disk cache. The populated-village run also re-baked 24 meshes that
  had just changed.
- Cold start (no cache, village): **63 s** on 4 cores. It was 128 s before Pilot 001's
  workshop meshes were moved onto the bake threads.
- The first-ever opening of a building is 4.1–4.7 s cold, then about 10 ms cached.
- The settlement and stress rows repeat the village block. Meshes are shared, so video
  memory does not grow with copies.
- Raw data: `bench/bench_*.json`, `bench/village_toggles.txt`, `bench/cold/`,
  `bench/warm/`.

**Findings:**

1. **Voxels are not cheap.**
   - A plain 7 × 5 m cottage at 1/24 m is ~630 k triangles (roof 341 k), and ~260 k at
     1/16.
   - The 10 × 8 m smithy is 437 k at 1/16 and 175 k at 1/10.
   - Per-voxel colour variation prevents greedy merging, so the cost is roughly the
     surface area divided by the voxel area.
   - A village of 1/24 m buildings would be ~5 M triangles before shadows. Voxel size is
     the LOD axis, and it is mandatory.
2. **Shadows were the largest single cost.**
   - In the lanes view, the sun's shadow pass drew more than the camera pass: 6.0 M
     triangles with it, 3.3 M without.
   - Shadow proxies (the 1/10 m shells cast the shadow, the visible meshes cast none) cut
     7.6 M → 6.0 M triangles in the lanes view and 7.2 M → 5.5 M in the overview. Shadow
     shapes are unchanged at this scale.
   - Interior point-light shadows were worse still. All cube shadows took the opened smithy
     from 9.9 M to 28.8 M triangles. Hence the one-shadowed-light policy.
3. **LOD halves the overview** (7.7 M → 3.9 M triangles, 736 → 181 draws, 2.3× faster on
   lavapipe).
4. **Point lights are cheap when shadowless.** Turning off all 6 lamps and ~19 window
   lights changed nothing measurable, because the Forward+ clustered renderer handles them.
   Volumetric fog and SSAO each cost roughly 5–10% of frame time (single runs, so the
   figures are noisy).
5. **Simulation is cheap but not free.**
   - 14 villagers cost 0.18 ms per tick and the 8-person workshop 0.11 ms.
   - 400 villagers (stress) cost 5.5 ms per tick in GDScript, about 14 µs per person. The
     view update (LOD decisions, poses) costs 1.0 ms per frame for them.
   - At that scale, update far and indoor people at a lower rate, or move the loop to
     native code.
6. **Opening a building** costs one threaded bake the first time it is ever opened: 4.1 s
   for the tavern and 4.7 s for the smithy, on 4 cores without a cache. After that it
   costs ~10 ms (cache). The near-LOD wall stub shows at once while the bake runs. The
   interior is freed on close, so memory does not grow with the number of buildings
   visited, beyond the mesh cache.
7. **Start-up.**
   - Cold: 63 s on 4 cores, with every mesh voxelised on the worker threads.
   - Warm: 12–14 s, of which loading meshes from disk is about 2 s. The rest is building
     recipes, cache keys and the scene.
   - A shipped pre-baked cache would make the first start like the second.
8. **More blocks need a further tier.**
   - The lanes and opened-building costs stay bounded as the settlement grows (5.7 M →
     9.6 M lanes, 9.8 M → 14.6 M opened, from 1 to 25 blocks), because distant blocks
     drop to the far LOD.
   - The overview of 9 blocks is 22 M triangles. A larger settlement needs a third, much
     coarser tier beyond ~80 m: a 1/4 m block mesh or a baked impostor per block.
9. **Memory:** about 0.95–1.15 GB of video memory reported by lavapipe for the village. The
   largest consumer is the vertex data of the fine LODs (each vertex carries colour, AO and
   two UV sets).

## 9. Known limitations

- **No GPU measurements.** All frame times are software-rendered. Draw calls, triangles,
  memory and CPU times are real.
- **No greedy meshing.** Colour noise is baked per voxel, so flat walls cost as much as
  rough ones. This is the largest remaining triangle saving (likely 3–6× on walls, floors
  and roofs) and needs colour variation moved into the shader.
- **LOD pops.** There is hysteresis but no cross-fade. The building swap at 40 m is
  visible if you look for it.
- **Simple villager life.** Villagers walk through each other, use a 0.5 m grid, and stand
  (no sitting or lying animations). Inside a building they teleport to their spot. People
  outdoors do not avoid the smithy's own people.
- **Single-storey buildings only.** The cutaway removes whole upper wall sections, with no
  fade. Very close cameras can look over a cut wall into the void under the roof proxy.
- **Larger-settlement tiles are copies of one block.** Only the centre block is
  interactive, and copies share one navigation grid.
- **First-start bake.** The first start voxelises all village meshes (63 s on 4 cores here),
  and the cache in the user folder is about 120 MB.
- **Large settlements.** There is no tier beyond the far LOD, so a 3 × 3 overview costs
  22 M triangles (finding 8).
- **Lightning arcs** are line segments drawn with an unshaded material. They read well in
  motion, but they are thin and do not pass through the glow pass at a distance.
- **The overview is wide.** At 16:9 with the panel open, the block's corners can touch the
  frame edge in the default view.

## 10. Recommended next step

1. **Profile on the target GPU.** Run `--scenario=…` with the in-game performance line on a
   mid-range Windows GPU and an integrated GPU. Confirm the triangle budget per tier, for
   example under 4 M in the overview and under 10 M in an opened building with its shadows.
2. **Greedy meshing with shader-side colour variation.** Move the per-voxel colour noise
   into `voxel_surface.gdshader` as a hash of the voxel coordinate, so the mesher can merge
   equal faces. Expect most of the remaining triangle cost to go. LOD distances can then be
   pushed out.
3. **Ship a pre-baked mesh cache** (or bake at install) so the first start is as fast as
   later ones.
4. **Decide the art-direction details on hardware.** Settle the voxel sizes per tier, the
   night brightness, and the strength of the auras, on a real display at 1080p and 1440p.
5. Only then plan production work: buildings authored as recipes or `.vox` models, the
   interior rules as engine features, and gameplay staying in Ember & Ash's own systems.
