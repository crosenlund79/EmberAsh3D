# Operation 003 — Beneath the Surface

**Date:** 8 December 2026
**Design baseline:** [`GAME_DESIGN.md`](GAME_DESIGN.md) v0.2 (raised from v0.1 in this operation; see its §14)
**Status of everything below:** presentation and demo. **No gameplay system was built.** What exists and how it was verified is tabulated in [`IMPLEMENTATION_STATUS.md`](IMPLEMENTATION_STATUS.md); the town's contents are listed in [`TOWN_INVENTORY.md`](TOWN_INVENTORY.md).

## 0. Classification (CLAUDE.md §2)

| Part of the brief | Class | Notes |
|---|---|---|
| Constitution v0.2 | ALIGNED (owner-approved change) | Version raised, §14 row added. |
| Gliding and Z-fighting | ALIGNED | Constitution §10 observations; fixed at the cause (§4). |
| Square district dioramas, autumn town | ALIGNED | §10 v0.2. District map and inventory are a **working model**. |
| Establishments and interiors, floor selector | ALIGNED / WORKING MODEL | No services, prices, rooms to rent, card game or brothel mechanics. |
| Smithy, sealed door, pond entrance, Underforge | ALIGNED / WORKING MODEL | §4. Layout is a placeholder; four cells fixed; no prisoner rules; no stronghold. |
| Two forms, transformation demo, inner voices | ALIGNED / WORKING MODEL | §3. A demo toggle with no rules. Placeholder text lines; no backstory; no voice audio. |
| Rendering rules, audio, UI | ALIGNED | §10. |
| Excluded by the brief | not built | Population lifecycle, suspicion/detection, prisoner management, essence, undead creation, party, combat, nemesis, Order/Chaos, stronghold, crafting/economy migration, legacy saves. |

No constitutional conflict was found. No paid service was used (no ElevenLabs, Suno or other credits): all audio is synthesised (§7).

## 1. What was built

- **The town:** four square district dioramas of 48 × 48 m laid edge to edge — Market Cross, Lantern Row, Ironhand Lane, The Harbour. Roads leave every outer edge, so the town reads as larger than what is shown. Autumn palette: dry and russet grass, drifts of fallen leaves, orange and red trees, haystacks and fields.
- **19 functional establishments**, each with a recognisable exterior (signs, awnings, lamps, materials by role) and a furnished interior per floor, with keepers and visitors at their places. **14 private houses** stay closed. The full list is in `TOWN_INVENTORY.md`.
- **Multi-storey buildings** (up to three storeys with jetties) with a contextual floor selector.
- **Brannoc's smithy** (Ironhand Forge): modest, orange forge, anvil, customer counter, clutter, quarters upstairs, and the old door in the back wall, permanently sealed.
- **The hidden entrance:** the pond west of the smithy, a thicket over an earth opening, and an ancient stone passage down.
- **The Underforge:** a separate diorama under Ironhand Lane: the old sanctuary turned study, the enclosed purple furnace directly beneath the forge, exactly four cells (three hold a bound captive in a fixed kneeling pose), servants' niches with four skeletal servants, an unfinished gallery. The sealed door's purple seal is visible from below.
- **Two protagonist forms:** human Brannoc (older, bearded, leather apron) and the Necro-smith (skeletal, dark robes, restrained purple), switchable at any time (F) as a demo control.
- **Inner voices:** short text lines in a parchment box, from the necromancer while Brannoc is human and from Brannoc while undead, including "Commoners... utterly beneath my stature." when a private house is clicked in human form (Brannoc answers differently in undead form).
- **Night** (N): genuinely dark, lit by windows, street lamps, the forge, lanterns and emissive materials.
- **Ambience:** district beds and positional sources (§7).
- **UI in the deadspace** (Ink & Parchment, darkening toward Gothic Noir below ground): district map, building names on hover, context panel (establishment, keeper, floor, who is present and what they do), floor selector, Underforge button, back button and Esc, demo buttons, help line.

## 2. Architecture: presentation, demo and world state

```
TownWorld (src/town/town_world.gd)          AUTHORITATIVE world state
  people: id, name, look, realm, district, building, floor, position,
          activity, pose target, walk phase, carried items
  protagonist: form, realm, location;  cells[4]: occupant or ""
        ^ writes                                   | reads only
TownDemo (src/town/demo/)                   TEMPORARY demo behaviour
  routes, spots, the protagonist's places,   stands in for systems that
  form / realm toggles, voice lines         do not exist; no rules
                                                   v
Presentation (src/town/*.gd)                TownMain (view state: realm,
  District, TownBuilding, Underforge,        district, building, floor),
  TownPeople, TownLighting, TownAudio,       TownHud
```

- **The world never reads what is rendered, selected or looked at.** Choosing a building or floor, travelling to a district or going below changes only `TownMain`'s view state. Who is where, doing what, and in which form, is decided by `TownWorld` as moved by `TownDemo`.
- **Data-driven:** the town (`town_data.gd`), the Underforge (`underforge_data.gd`), the cast (`demo/town_cast.gd`) and the recipes (`src/recipes/town_buildings.gd`, `furnishings.gd`, `underforge_props.gd`, `forms.gd`) are data or pure functions; the nodes build from them.
- **Demo data is separated** in `src/town/demo/`: deleting that folder leaves a town with no movement and no demo controls, and nothing else depends on it.
- **Future requirements** (not built): a persistent, serialisable world state with an event bus; real NPC schedules; services in the establishments; captive and cell rules; transformation rules; suspicion; the expansion beyond four cells.

## 3. Rendering rules (as built)

| Rule | How |
|---|---|
| Only the viewed district fully rendered | The viewed district is "full" (all props, lights, animals, people, near and far LOD). Neighbours are "far": terrain, building shells at 1/5 m and large props only, no lights, people or animals. Nothing else exists. Travelling swaps the levels; meshes are cached, so returning re-instances. |
| Exteriors only when nothing is selected | No interior nodes exist for a closed building. |
| Only the selected building's interior, only the active floor | Opening builds the active floor at 1/24 m with its furniture, lights and people. The roof and the floors above are hidden but keep casting the sun's shadow (coarse proxies); floors below show their exterior shell. Changing floor frees one interior and builds the next. |
| Escape returns to the overview | Esc steps back one level: floor/building → district overview; Underforge → surface. |
| Zoom LOD for characters | Outdoor people: rig at 1/48 m within 22 m, flipbook at 1/16 m beyond. Indoor, underground and bound people always use the rig (they are only drawn when close). |
| Underground separate; hidden costs nothing | The Underforge is one scene branch built on the first visit; while above ground it is invisible and its lights are off. While below, every district is invisible. |
| Underground lighting | No sky below ground: a dim, cool light from above (the cut-away diorama convention), a low ambient, the shadowed purple furnace light and five small shadowless lights (brazier, seal, candles, ritual ring). The first capture run showed the rooms almost black apart from emissive details; the fill and ambient were added after that review. |
| Dark nights, emissive preferred | Windows, lamps, the furnace, the seal and the braziers glow by emissive material; real lights are few and mostly shadowless (one shadowed light per opened interior and for the furnace). |

## 4. The playtest observations: causes and fixes

### 4.1 Character gliding

Reproduced in Pilot 002 and measured with `tools/test_gait.gd`, which walks a character in a straight line exactly as the simulation does and tracks the ankle of the foot in stance (stance defined by the walk phase). **Slip** = the planted foot's horizontal speed relative to the body's speed: 0 is a planted foot, 1 is pure gliding.

There were two separate problems:

1. **Far characters had no walk at all.** Beyond the LOD distance (24 m in Pilot 002), a person was one static mesh in the rest pose, slid along the ground with a small bob. This is the "intermittent" part: people glided whenever the camera was far enough away. **Fix:** `CharFrames` bakes a flipbook per look (idle and 8 walk frames, merged at 1/16 m, cached), and the view picks the frame from the walk phase. One draw call per person, as before.
2. **Near characters' planted feet slid.** Three causes:
   - The thigh swing was `0.5 * sin(phase)`. The body moves at constant speed, but with a sine the planted foot moves back slowly at heel strike and toe-off and about 1.6 times the average mid-stance, so it slides forward and back under the body whatever the stride. **Fix:** `Anim.leg_angle` keeps the same extremes and timing, but in stance the ankle moves back at a constant rate; the swing half eases forward.
   - The walk phase advanced by distance / (1.45 hip heights) for every build. Measured on the skeleton, an average human's stride is 1.72 hip heights, and halflings and dwarves differ again. **Fix:** `Sim.stride_len(dims)` measures each body's stride on its own skeleton (cached).
   - The pose blended toward the walk target at 9/s, which lags and shrinks the swing. **Fix:** walking blends at 30/s; other activities are unchanged.

Measured (`godot --headless --path . -s tools/test_gait.gd`, 120 Hz, stance ends trimmed 8%):

| Build | Gait | Stride (m) | Slip mean | Slip p90 |
|---|---|---|---|---|
| average | Pilot 002 | 1.305 | 0.634 | 1.357 |
| average | new curve and stride, old blend | 1.551 | 0.247 | 0.800 |
| average | **Operation 003** | 1.551 | **0.035** | **0.045** |
| heavy | Pilot 002 | 1.247 | 0.632 | 1.355 |
| heavy | **Operation 003** | 1.480 | **0.037** | **0.052** |
| slim | Pilot 002 | 1.334 | 0.636 | 1.358 |
| slim | **Operation 003** | 1.588 | **0.035** | **0.047** |
| halfling | Pilot 002 | 0.638 | 0.558 | 1.510 |
| halfling | **Operation 003** | 0.664 | **0.067** | **0.182** |
| dwarf | Pilot 002 | 0.725 | 0.574 | 1.451 |
| dwarf | **Operation 003** | 0.790 | **0.053** | **0.109** |

The remaining slip comes from the knee bend and hip bob, which the curve does not compensate for; it is small enough not to read as sliding. The fixes are in shared code (`src/core/anim.gd`, `sim.gd`, `char_frames.gd`), so Pilots 001 and 002 and the town all have them.

### 4.2 Z-fighting on interior floors

**Cause:** Pilot 002's interior floors (planks or flagstones) had their top face at y = 0, and the terrain's top layer, at the same height, continued under every building. Two coplanar surfaces with different colours flicker against each other as the camera moves. This explains why it was seen only on floors, and only in opened buildings (the floor is built only then).

**Fix (Pilot 002):** the terrain generator leaves out the top layer inside each building footprint (the walls cover the cut edge). **Town:** ground floors are raised 1/12 m above the street, upper floors are slabs 0.24 m thick at their own height, and the terrain does not need to be cut. No depth offset or other masking is used.

**Verified** in every interior capture (`screenshots/op003/06–18`). Pilot 002's fix was checked by reading the terrain generator only, not by a new Pilot 002 capture.

## 5. Performance

Measured in the cloud container with **lavapipe, a CPU Vulkan driver: no GPU was available.** Frame times are relative only, and are not a statement about real GPUs. Triangle and draw-call counts do transfer. Full table: [`bench/op003_software.md`](bench/op003_software.md).

Summary (1280 × 720, tilt-shift off):

| View | Triangles | Draw calls | People drawn (rig + flipbook) | Video memory |
|---|---|---|---|---|
| District overviews, day (four) | 5.1–6.3 M | 267–318 | 7–18 | 1.2–1.35 GB |
| Street level, harbour / Lantern Row at night | 4.8–5.5 M | 287–289 | 9–14 | 1.24–1.35 GB |
| The inn's taproom open, night (busiest view) | 7.5 M | 500 | 15 | 1.56 GB |
| The inn's guest rooms (floor 2) | 5.6 M | 170 | 10 | 1.59 GB |
| The smithy open, day | 5.4 M | 457 | 10 | 1.37 GB |
| The Underforge overview / furnace close-up | 4.1 / 3.0 M | 337 / 143 | 8 | 1.3 GB |

- **Only the viewed district is full.** The neighbouring districts drawn past the edges at 1/5 m shells cost about a quarter of their 1/10 m triangles; without that tier an overview measured 11.5 M triangles during development, now 5–6 M. The district plinths were 611 k triangles each as voxels and are now two boxes.
- **People:** of about 110 simulated people, 7–18 are drawn in any view; the rest cost nothing to draw.
- **Memory:** the review found the voxel mesh cache kept every visited district and interior in video memory (3.1 GB after a short tour). The cache is now weak; the same tour peaks at 1.6 GB and returns to 1.3 GB (table in the bench file).
- **Start-up:** about 5 s with a warm disk cache; about 140 s for the first, cold start (all voxelisation, 4 cores).
- Frame times on the software renderer were 1–3 s per frame and mean nothing for hardware. **Greedy meshing (roadmap V3) remains the largest available saving**, and the triangle counts above, not the frame times, are the figures to take to a GPU test (V1).

## 6. Known limitations

- **No GPU measurements.** The Windows build was exported in the container and has not been run on Windows or a real GPU.
- **First start is slow:** voxelising the whole town and cast takes over two minutes on a 4-core CPU (about 140 s measured here); later starts load the disk cache (about 5 s here). The cache grows to several hundred MB in the user folder.
- **Travelling to a district** reloads its near meshes from the disk cache (they are freed when it is left), which can cause a short hitch on arrival.
- **The Underforge is lit for readability** by a dim fill from above; whether it is dark enough, or too dark, needs judging on a real monitor and GPU.
- **A bright, blown-out patch** appears on a white surface at the docks in direct sun (`screenshots/op003/03`); not investigated.
- **No sitting, lying or seated card-playing poses.** People at tables, card tables and beds stand or lean. Captives use one fixed kneeling pose.
- **People do not avoid each other** and walk fixed lanes; there are no doors opening.
- **Ambience loops** converted from the legacy project may click at the loop seam; spatial mixing was checked only by reading levels, not by listening on speakers.
- **No time-of-day cycle**, only the day ↔ night toggle.
- **The Underforge layout, the district map and the establishments' names and roles are working models,** not decisions.
- **Inner-voice lines are placeholders.**
- Interiors are fixed per floor template; most rooms of the same template look alike apart from their seeded variation.
- The voxel mesher still has no greedy meshing (roadmap V3); this is what limits the triangle budget.

## 7. Audio provenance

All sounds are project-owned synthesis; no paid service and no generated voices. Ambience beds and effects come from the legacy project's own numpy synthesiser (DNDBlacksmith `game/tools/audio/make_audio.py`, copied read-only and converted to Ogg Vorbis). The Underforge drone and the furnace roar were synthesised for this operation (`tools/audio/synth_underforge.py`). Details: [`ASSET_LICENSING.md`](ASSET_LICENSING.md).

## 8. Presentation, demo and future requirements

| Kind | What |
|---|---|
| **Presentation (kept)** | Districts, buildings, interiors, floor selection, LODs, lighting, night, Underforge diorama, both forms' appearance, UI, audio, the gait and Z-fight fixes. |
| **Demo (temporary)** | `src/town/demo/`: the people's routes and spots, the protagonist's places, the form and realm toggles, the voice lines, the captives in three cells. To be replaced by real systems. |
| **Future requirements (not built)** | Persistent world state and event bus; NPC schedules; services in establishments; Ironfront at Barnaby's; transformation rules; secrecy and suspicion; captive and cell rules; essence; undead creation; expansion beyond the modest accommodation; a time-of-day cycle; GPU profiling. |

The next operation is not started; it needs the owner's authorization.
