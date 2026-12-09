# Operation 004 — Performance First

**Date:** 8–9 December 2026
**Design baseline:** [`GAME_DESIGN.md`](GAME_DESIGN.md) v0.2 (unchanged)
**Status of everything below:** technical work on the Operation 003 presentation. **No gameplay, no new content, no world expansion.** What exists and how it was verified is in [`IMPLEMENTATION_STATUS.md`](IMPLEMENTATION_STATUS.md).

> **No GPU was available.** The container has none: every frame time here comes either from the headless main thread (no rendering at all) or from lavapipe, Mesa's CPU Vulkan driver, at 1–3 s per frame. They are relative numbers. Triangle counts, draw calls, node counts, load times on the CPU side and memory do transfer. The Windows build has not been run on Windows or a real GPU (roadmap V1).

## 0. Classification (CLAUDE.md §2)

| Part of the brief | Class | Notes |
|---|---|---|
| Baseline, stress tests, overlay, measurements | ALIGNED | Constitution §10: "Benchmark progressively larger populations, day/night scenes, camera zooms and selected-building states; report frame time, draw calls, memory and CPU/GPU bottlenecks where available." |
| One active district; inactive ones not rendered or processed | ALIGNED | §10: "Only the currently viewed district needs full rendering." The dioramas are "potentially adjacent": showing them one at a time changes Operation 003's presentation (neighbours were drawn as coarse shells past the edges), not the constitution. |
| Progressive loading, loading indicator, caching | ALIGNED | Technical work inside the authorized scope. The indicator lives in the existing interface deadspace (§10). |
| Rendering optimisation; verifying interior rules | ALIGNED | §10: "Disable or cull unnecessary interior geometry, animations, lighting, shadows and effects." |
| `--crowd=N` population multiplier | ALIGNED (tooling) | A benchmarking switch in the demo layer (`src/town/demo/`): N times the demo walkers. Not a game option; no rules. |
| Architecture recommendation | ALIGNED | Recommendation only (§7 below). Nothing structural was rewritten. |

No conflict with the constitution was found. Simulation stays independent of presentation: `TownWorld` and the demo never read what is loaded or shown; unloading a district frees only its nodes.

## 1. Results in one table

Headless main thread, warm disk cache, same scenarios before and after (`tools/perf_town.gd`; full tables in [`bench/op004_cpu_before.md`](bench/op004_cpu_before.md) and [`bench/op004_cpu_after.md`](bench/op004_cpu_after.md)). **Max frame** is the longest single frame: the freeze the player feels.

| Scenario | Before: max frame | After: max frame | Before: time | After: time |
|---|---|---|---|---|
| Start-up to the first view | one frame of **5.2 s** | 0.2 s | 5.2 s | **1.5 s** |
| First visit to a district | **2.3–3.1 s** | 22–92 ms | 3.4–4.3 s | 1.3–1.5 s |
| Return visit to a district | **1.6–2.4 s** | 16–18 ms | 2.8–3.5 s | 0.8–1.2 s |
| Rapid switching (12 travels, one every 6 frames) | 2.8 s | 58 ms | 6.6 s | 0.8 s |
| Open an interior (smithy, inn) | 187–222 ms | 18–21 ms | — | 0.16–0.2 s |
| Change floor | 136–286 ms | 10–20 ms | — | 0.05–0.19 s |
| Go below (incl. travel to Ironhand Lane) | 1.7 s | 66 ms | 5.2 s | 4.4 s (camera move and fades) |
| Soak: 4 × (4 districts, smithy, Underforge) | 2.7 s, 20 frames > 100 ms | 98 ms, **0 frames > 100 ms** | 74.9 s | 45.3 s |
| Cold start (no disk cache), to the first view | 72.6 s, frames up to 1.3 s | **6.3 s**, frames ≤ 0.15 s | — | everything for the start district after 20 s |
| Nodes in the scene, district overview | 900–1,190 | 552–676 | | |

District loads (`tools/perf_districts.gd`, [`bench/op004_district_loads.md`](bench/op004_district_loads.md), [`…_cold.md`](bench/op004_district_loads_cold.md)). *View*: until the district's structure stands and the fade can lift. Add the fade itself (0.15 s out, 0.2 s in).

| Where the meshes come from | View | Every stage done |
|---|---|---|
| Memory (a recent visit, in the cache) | **0.01 s** | 0.02–0.03 s |
| Disk cache (any later start) | **0.17–0.36 s** | 0.57–0.88 s |
| Nothing cached (voxelised on the spot; first start, before the background bake has reached it) | 3.8–5.9 s | 14–20 s |

Before, every visit took 1.6–3.1 s in **one frozen frame** plus a 1.2 s camera glide, cached or not (the cache was weak, so it always went to disk, on the main thread).

Rendering (lavapipe, 1280 × 720; [`bench/op004_software.md`](bench/op004_software.md) against [`bench/op003_software.md`](bench/op003_software.md)): see §4.3.

## 2. What made it slow (measured, before)

1. **Every mesh was read from disk on the main thread, all in one frame.** The disk cache was Godot's compressed `.res`: decoding 600 meshes cost 2.8 s on the main thread. A district visit froze for 1.6–3.1 s, start-up for 5.2 s, an interior for 0.14–0.29 s.
2. **The memory cache was weak** (Operation 003 had made it weak to stop video memory growing to 3 GB), so every return visit went back to disk.
3. **Neighbouring districts and the Underforge were always loaded,** and a travel converted the old district to its far shell, which also cost a load.
4. **Cold bakes ran at low thread priority,** which Godot caps at about one thread on four cores: the first start took 72.6 s with the screen frozen.
5. **Hashing recipes on the main thread.** A mesh's cache key was the MD5 of its recipe as text: about 0.5 s per district, every visit, invisible until the loads stopped hiding it.
6. **Fat vertices:** 56 bytes per vertex (position, normal, colour and two UV sets as floats) for data that needs 20.

## 3. What changed

### 3.1 One active district

- Only the viewed district exists as nodes. Leaving it frees its terrain, buildings' exteriors, props, lamps and window lights (`District.unload`); its `TownBuilding` nodes keep only their data. Inactive districts are hidden and `PROCESS_MODE_DISABLED`.
- The Underforge is built when the view goes below and freed on the way up; while it is shown, the surface district is freed. The surface and the Underforge are never loaded together.
- District state (who is where, what is open) lives in `TownWorld` and `TownData`, never in the visuals, so nothing is lost.
- **Travel is a short fade** (0.15 s out, 0.2 s in) instead of the 1.2 s camera glide. Edge panning still travels, keeping the view. Asking for another district during a travel abandons the first load.
- The neighbour shells past the edges are gone, and with them the 1/5 m building tier (`VS_DIST`). Beyond a district's edge is the dark room around the diorama.

### 3.2 Progressive loading

`District.load_staged` raises a district in stages, cheapest and most important first. Each stage's meshes are prepared on worker threads; its nodes are created at most 4 ms per frame.

| Stage | What | Notes |
|---|---|---|
| 1 ground | terrain, plinth, sea | |
| 2 buildings | exterior shells and roofs (1/10 m) with their shadow proxies | |
| 3 landmarks | trees, ships, stalls, the crane and other large props | the fade lifts here (or waits up to 0.6 s for stages 4–5, so they do not pop in) |
| 4 townsfolk | outdoor people are drawn from here on | the people's meshes are built once per run |
| 5 details | small props, street lamps, window light | |
| 6 close-up detail | near LODs of buildings (1/16 m) and props | drawn only within 40 m / 24 m, so invisible at the overview: no pop-in |

Interiors stay unloaded until a building is selected, and then only the active floor (unchanged rule). Their meshes now load on worker threads, so opening a building or changing floor no longer freezes a frame.

A load has a ticket. Cancelling it (another travel) skips every mesh nobody else waits for, and node creation stops at its next frame slice. A mesh already being loaded by another request is waited for, not loaded twice.

### 3.3 Loading indicator

Under the district map, in the left margin: "Raising Market Cross — buildings" with a progress bar driven by the real count of meshes done in each stage. It fades in and out and appears only while a district or the Underforge is being raised. At the very first start, the title card shows progress until the first district's structure stands. Screenshot: [`screenshots/op004/op004_loading_indicator_market.png`](../screenshots/op004/op004_loading_indicator_market.png).

### 3.4 The mesh pipeline (VoxBake v4)

- **Compact vertex: 20 bytes instead of 56.**
  - Position stays as three floats.
  - Colour and AO are one RGBA8 attribute (the colour was already stored as 8-bit, so nothing is lost).
  - The bevel UVs, face direction, gloss and emit kind are packed into a second RGBA8 attribute.
  - The shader rebuilds the normal from the face direction.
  - Same values, same precision: screenshots match Operation 003's.
  - About 2.4× less mesh memory and data to move, including indices.
- **New disk format** `user://voxcache/<key>.vxm`: the compact arrays, zstd-compressed. It is read, decoded and uploaded on worker threads (the real renderer creates meshes on workers; the headless dummy renderer is not thread-safe for that, so tools and tests upload on the main thread, a few ms per frame).
  - The complete town (every district, interior, person and the Underforge) is **332 MB in 1,736 files**; Operation 003's cache was 863 MB in 2,946.
  - Files are written under a temporary name and renamed, so a crash never leaves half a file.
- **Interactive loads use every worker; background work uses the low-priority pool.**
- **First start:** the start district is voxelised first (all cores). Then everything else (the other districts, the Underforge, every interior) is written to the disk cache by one low-priority worker in the background, while the player looks around. A district reached before that finishes is voxelised on demand, with progress shown.
- **Recipe hashing:** keys hash the recipe's binary form (6× faster than its text). Each building's recipe hashes are memoised. Building recipes are made on first use, one building per frame, not all 70 at start-up (0.65 s).
- **Quitting during background work:** closing the game while meshes were still being made (on a first start, for example) crashed it on exit. Shutting down now collects every worker task and releases every cached mesh while the renderer still exists. Verified by quitting the town and Pilot 002 at several points of a cold start and of a warm one.
- **Deterministic recipes:** each part's noise seed was a running global counter, so a recipe, and its cache key, depended on what was built before it. It is now seeded per building, per look and for the Underforge walls.

### 3.5 Caching: limits and invalidation

| Level | What | Limit | Invalidation |
|---|---|---|---|
| Memory, strong | LRU of recently used meshes (`VoxBake.BUDGET`) | **768 MB** of vertex and index data. A district at full detail is about 300 MB, so the active district plus roughly the previous one stay resident, with recent interiors. Over budget, the least recently used go. | Content-addressed: a changed recipe is a new key. |
| Memory, weak | every mesh some node still shows | no extra cost (shared with the nodes) | freed with its last user |
| Disk | `user://voxcache` | written-oldest files go once it holds more than 1.5 GB (down to 1 GB), checked in the background at start | files of older formats (`v3` `.res`) are deleted at the first start; a format change bumps `VoxBake.VERSION` |

Measured: the strong cache rises to its 768 MB budget and stays there. Over the soak (16 districts visited, smithy, Underforge), the headless process's static memory stayed at 944–955 MB from the first lap to the last, and the node count returned to 595 each time.

### 3.6 Rendering and per-frame work

- **Terrain undersides are no longer meshed:** about 74,000 triangles per district that could never be seen.
- **Positional shadow atlas** 8192 → 4096. It holds one shadowed light (an interior's fire, or the Underforge furnace); its share is still 2048² per light. This saves about 192 MB of video memory.
  - The directional (sun) atlas stays at 8192: halving it would visibly soften the town's shadows.
- **Lamps and window lights** are created hidden. By day TownLighting no longer touches them every frame. The room fog is placed when the selection changes, not every frame.
- **People:** unchanged LOD rules (a posed rig within 22 m, a baked flipbook beyond, nothing for people elsewhere). The townsfolk stage gates them so they never appear before their district.

### 3.7 The interior rules, verified

Node counts from the harness (the scene tree is the cost: nothing exists that is not in it).

| Rule | Measured |
|---|---|
| The overview shows exteriors only | 595 nodes at the Ironhand overview; no interior node exists. |
| Only the selected interior | Opening the smithy adds about 140–250 nodes (its floor, furniture, lights, fire). Closing it returns to exactly 595. |
| Only the active floor | Smithy floor 1: 617–724 nodes; floor 0: 738–845. The other floor's nodes are gone, not hidden. |
| The underground is separate | Below: 668 nodes, and no surface district exists. Back up: 595, and no Underforge node exists. Before Operation 004, the Underforge and the neighbour shells were always in the tree (1,166 nodes at rest). |
| Hidden interiors consume nothing | After open/close ×4 the count is back at 622 (Market Cross baseline); memory flat. |

### 3.8 Developer performance overlay (F3)

**F3** toggles it, and the setting is saved (`DevSettings`, `user://settings.cfg`). It is off by default and replaces Operation 003's always-on two-line readout. It shows:

- frames per second, frame time and process time;
- draw calls and triangles;
- video and static memory;
- the node count, and people drawn in detail, drawn simply and not drawn;
- the last district load: total time and time to view;
- the mesh cache: count, MB against the budget, hits, disk loads, bakes, evictions;
- the background bake's progress.

Screenshot: [`screenshots/op004/op004_perf_overlay_ironhand.png`](../screenshots/op004/op004_perf_overlay_ironhand.png).

## 4. Measurements

### 4.1 Main thread (headless)

Tables:

- before: [`bench/op004_cpu_before.md`](bench/op004_cpu_before.md);
- after: [`bench/op004_cpu_after.md`](bench/op004_cpu_after.md);
- cold start: [`bench/op004_cold_before.md`](bench/op004_cold_before.md), [`bench/op004_cold_after.md`](bench/op004_cold_after.md).

The median frame is unchanged at about 2.5–4 ms; the gains are all in the spikes (§1).

The few frames of 50–100 ms left in the soak come from three places:

- making a building's recipe the first time it is seen (20–80 ms per large building, behind the fade);
- freeing a district's nodes;
- one terrain mesh uploaded in a single piece on the headless path.

### 4.2 Population sizes

Main-thread frame time with 1, 2, 4 and 8 times the demo walkers (`tools/perf_crowd.gd --crowd=N`, headless, 4 cores; [`bench/op004_crowd.md`](bench/op004_crowd.md)). `--crowd` is benchmark tooling only; the demo population is unchanged.

| Crowd | People simulated | View | Drawn, rig | Drawn, flipbook | Median | p95 | Max |
|---|---|---|---|---|---|---|---|
| 1 | 109 | Market Cross overview, day | 0 | 18 | 2.3 | 2.4 | 3.1 |
| 1 | 109 | Market Cross street level, day | 11 | 7 | 2.4 | 2.6 | 3.3 |
| 1 | 109 | Market Cross street level, night | 11 | 7 | 2.5 | 2.6 | 3.3 |
| 2 | 145 | Market Cross overview, day | 0 | 27 | 3.3 | 4.7 | 5.8 |
| 2 | 145 | Market Cross street level, day | 18 | 9 | 3.5 | 3.6 | 5.0 |
| 2 | 145 | Market Cross street level, night | 19 | 9 | 3.6 | 3.7 | 4.8 |
| 4 | 198 | Market Cross overview, day | 0 | 45 | 4.8 | 5.4 | 5.7 |
| 4 | 198 | Market Cross street level, day | 33 | 13 | 5.3 | 6.8 | 8.8 |
| 4 | 198 | Market Cross street level, night | 33 | 12 | 5.4 | 6.9 | 8.6 |
| 8 | 312 | Market Cross overview, day | 0 | 93 | 8.1 | 8.4 | 9.2 |
| 8 | 312 | Market Cross street level, day | 69 | 21 | 8.8 | 9.5 | 11.2 |
| 8 | 312 | Market Cross street level, night | 68 | 20 | 8.8 | 9.3 | 9.8 |

Cost grows linearly, about 0.03 ms per simulated person, and stays under 10 ms at nearly three times today's population. Most of it is animation of the people on screen. This is CPU time only; skinned rigs also cost GPU time that was not measured.

### 4.3 Rendering (software renderer)

Software renderer (lavapipe, 1280×720, 30 frames per view), same views and order as Operation 003. Before: [`bench/op003_software.md`](bench/op003_software.md); after: [`bench/op004_software.md`](bench/op004_software.md). **These frame times are a CPU rasteriser's, useful only for relative comparison; they say nothing about a real GPU.**

| View | Triangles (M), before → after | Draw calls | Frame ms mean, before → after | Video mem MB |
|---|---|---|---|---|
| ironhand overview, day | 5.92 → **2.51** | 318 → 147 | 3125 → **1538** | 1162 → 604 |
| market overview, day | 5.95 → **3.54** | 289 → 175 | 2812 → **2038** | 1326 → 918 |
| lantern overview, day | 6.29 → **3.83** | 267 → 145 | 2922 → **2129** | 1346 → 1150 |
| harbour overview, day | 5.08 → **3.00** | 275 → 174 | 2754 → **1793** | 1238 → 1140 |
| harbour street level, day | 5.53 → **3.91** | 289 → 223 | 1786 → **1594** | 1238 → 1140 |
| lantern overview, night | 6.26 → **3.84** | 268 → 149 | 3027 → **1942** | 1350 → 1140 |
| lantern street level, night | 4.80 → **3.86** | 287 → 325 | 1937 → **1647** | 1350 → 1140 |
| inn taproom open, night | 7.54 → **6.41** | 500 → 488 | 2347 → **1866** | 1563 → 1180 |
| inn guest rooms (floor 2), night | 5.61 → **4.88** | 170 → 155 | 2569 → **2140** | 1592 → 1179 |
| smithy open, day | 5.36 → **4.54** | 457 → 441 | 2067 → **1676** | 1367 → 1180 |
| Underforge overview | 4.05 → **4.04** | 337 → 339 | 2029 → **1688** | 1295 → 1182 |
| Underforge furnace close | 2.96 → **2.96** | 143 → 145 | 1071 → **892** | 1295 → 1182 |
| ironhand overview, day, after the tour | 5.91 → **2.50** | 314 → 140 | 3238 → **1368** | 1295 → 1182 |

What changed:

- **Overviews: 2.5–3.8 M triangles instead of 5.1–6.3 M**, and about half the draw calls, because the neighbouring districts are no longer drawn. Frame time falls by 25–50%.
- **Interiors and street level: 10–20% fewer triangles** (terrain undersides, the neighbours' ground) and 10–20% faster.
- **The Underforge is unchanged in triangles** (it was already alone on screen) but about 15% faster, from the compact vertex format.
- **Video memory: about 1.15–1.18 GB at most, against 1.24–1.59 GB.** It rises over the first three districts as the strong cache fills (meshes in the cache stay in video memory), then stays flat. The cache budget (768 MB, estimated) is the lever if integrated GPUs need less.


## 5. Assessed and not done

| Idea | Finding |
|---|---|
| MultiMesh / instancing | Identical props already share one mesh. District overviews are now about 140–180 draw calls and the busiest interior under 500 (§4.3), which Forward+ handles easily. Merging instances would save little and complicate per-prop LOD and picking. Not done. |
| Static consolidation (one mesh per building) | Same reason: draw calls are not the bottleneck; triangles are. It would also defeat the per-storey hiding the floor rules need. |
| Directional shadow atlas 8192 → 4096 | Halves the sun's shadow resolution, visible on the voxel bevels. Kept at 8192 (visual identity). |
| Reduced animation for distant people | Already in place: beyond 22 m a person is a flipbook frame, not a posed rig; unseen people are not posed at all. |
| Transparency and particles | The sea is the only large transparent surface (one plane). Fire and embers exist only in an open interior or the Underforge. Nothing to remove. |
| Hiding downward building faces | About 14% of building triangles, but visible under eaves and jetties: kept. |
| GPU readback to cache uploaded meshes | Hung the software renderer; abandoned. |

## 6. Remaining bottlenecks

1. **Triangles.** A district at the overview is 2.5–3.8 M triangles; the busiest interior view (the inn taproom) 6.4 M (§4.3). Every exposed voxel face is two triangles. This is the dominant GPU cost, and the only one this operation could not reduce materially without losing the look. It decides whether the town runs on integrated GPUs.
2. **Cold voxelisation.** 14–20 s of CPU per district on four cores, about 70 s for the whole start set. It is hidden behind the background bake on first start, but a player who travels at once on a new machine waits.
3. **GPU-side unknowns.** Fill rate, shadow cost (8192² sun atlas, two splits), SSAO, volumetric fog and glow have never been measured on hardware.
4. **First-time recipe building** (20–80 ms per large building, on the main thread, because the recipe code shares one random generator). It happens once per building per run, behind the travel fade.

## 7. Architecture viability

**Verdict: the architecture holds.**

The scene, district and loading structure is sound. With one active district, staged loading, worker-thread meshing and bounded caches, the CPU side is responsive:

- no freezes;
- travel in a fraction of a second from disk, instant from memory;
- memory flat over repeated transitions.

Nothing in the design of districts, interiors, floors or the Underforge needs to change for the full game.

**The one fundamental bottleneck is the triangle count of face-culled voxel meshes.** Every visible voxel face costs two triangles, even on a flat plastered wall, because colour noise, AO and the bevel are baked per voxel into vertices.

**Smallest effective change (recommendation, not done; needs approval as its own milestone): greedy meshing with shader-side detail** (roadmap V3):

- merge coplanar faces of the same material into large quads;
- move the per-voxel detail into the fragment shader:
  - colour noise from a world-space hash of the voxel cell;
  - the bevel from `fract(position / voxel size)`;
  - AO from a small per-quad AO texture or vertex corners.

Expected 3–6× fewer triangles on walls, floors, roofs and terrain (Pilot 002 estimate). It changes the mesher and the shader, not the scene structure, the caches or the loading. It must be checked against the current look shot by shot.

Alternatives considered:

- **Pre-baked meshes shipped with the build** (roadmap V4): removes the cold start; the disk format is now compact enough (332 MB) to ship. Cheap. It complements V3, but does not reduce GPU load.
- **Coarser voxels in the overview:** cheap, but visibly changes the identity.
- **Smaller dioramas:** reduces content, which the brief excludes.
- **A hybrid** (meshed props, voxel terrain and buildings): a much larger rewrite for a smaller gain than V3.

Before either V3 or anything else: **run the Windows build on a real GPU (V1).** If a mid-range GPU holds 60 fps at 4–6.5 M triangles, V3 can wait.

## 8. Limitations

- No GPU or Windows measurement (see the top of this file).
- Headless numbers use the main thread for mesh upload (the dummy renderer is not thread-safe there); in the real renderer that work is on the workers, so real main-thread numbers should be slightly better.
- **The memory budget is an estimate** of vertex and index bytes, not a measured GPU allocation. Godot's 16-bit indices for small meshes make it conservative.
- **The first start still needs about two minutes of CPU** to voxelise everything, now in the background.
- **Travel is a fade, not a glide** (the brief preferred speed). Edge panning fades too.
- `--crowd` multiplies only the demo's outdoor walkers.

## 9. Files

| Area | Files |
|---|---|
| Mesh pipeline | `src/voxel/vox_bake.gd` (v4), `voxel_mesher.gd` (compact vertex), `voxel_grid.gd`, `shaders/voxel_surface.gdshader` |
| Districts and loading | `src/town/district.gd`, `town_building.gd`, `town_main.gd`, `underforge.gd`, `town_people.gd`, `town_terrain.gd` |
| Interface | `src/town/town_hud.gd` (indicator, overlay), `src/core/dev_settings.gd` (F3 setting) |
| Per-frame work | `src/town/town_lighting.gd` |
| Settings | `project.godot` (positional shadow atlas) |
| Demo (benchmarking switch) | `src/town/demo/town_demo.gd` (`--crowd`) |
| Tools | `tools/perf_town.gd`, `perf_districts.gd`, `perf_crowd.gd` (new); `bench_town.gd`, `capture_town.gd` (wait for staged loading; `--set=op004`) |
