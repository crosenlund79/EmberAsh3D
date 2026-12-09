# Ember & Ash (EmberAsh3D)

> Forge their weapons. Harvest their power. Inherit their world.

**Ember & Ash** is a dark medieval fantasy game. It combines blacksmithing, a living-world simulation and the covert management of adventuring parties. The player is an undead necromancer masquerading as a human blacksmith.

This repository is the game's **active development repository**. It is a Godot 4.7 project with a detailed voxel visual direction.

## Start here

| Document | What it is |
|---|---|
| [`docs/GAME_DESIGN.md`](docs/GAME_DESIGN.md) | **The Game Design Constitution: the authoritative design baseline.** Read it before any milestone. |
| [`CLAUDE.md`](CLAUDE.md) | Mandatory development rules for every session |
| [`docs/IMPLEMENTATION_STATUS.md`](docs/IMPLEMENTATION_STATUS.md) | What actually exists in this repository, and how it was verified |
| [`docs/ROADMAP.md`](docs/ROADMAP.md) | Proposed sequencing and backlog. Nothing in it is authorized. |
| [`docs/DESIGN_RECONCILIATION.md`](docs/DESIGN_RECONCILIATION.md) | How the existing pilots and the legacy game (DNDBlacksmith) compare with the constitution |
| [`docs/README.md`](docs/README.md) | Index of all documents, with their authority and status |

**What is here today:** two visual and technical pilots and one presentation demo, Operation 003. **No gameplay system is implemented yet.** The legacy 2D Ember & Ash, with its gameplay systems, is `crosenlund79/DNDBlacksmith`, which is read-only. Its heroic premise is superseded by the constitution wherever the two conflict.

- **Operation 003: Beneath the Surface (the default scene).** The autumn market town as four adjacent square district dioramas, with:
  - 19 functional establishments with furnished interiors (no gameplay), multi-storey floor selection, private houses closed;
  - Brannoc's modest smithy with its permanently sealed door;
  - the hidden pond entrance and the Underforge as a separate diorama (purple furnace beneath the forge, four cells);
  - both protagonist forms with a rule-free demo toggle and text inner voices;
  - dark nights, ambient spatial audio, and the gliding and Z-fighting fixes.

  Write-up: [`docs/OPERATION_003.md`](docs/OPERATION_003.md). Inventory: [`docs/TOWN_INVENTORY.md`](docs/TOWN_INVENTORY.md). Stills: [`screenshots/op003/`](screenshots/op003/).
- **Operation 004: Performance First** (on top of Operation 003). A technical pass with no new content:
  - one district shown at a time, raised in stages on worker threads, with a progress indicator under the map;
  - travel is a short fade: about 0.2–0.4 s from the disk cache, instant from memory (before: a 1.6–3.1 s freeze);
  - a compact mesh format and bounded caches;
  - an F3 developer performance overlay;
  - measurements before and after, and an architecture assessment.

  Write-up: [`docs/OPERATION_004.md`](docs/OPERATION_004.md).
- **Pilot 002: voxel village** (`-- --pilot002`). A voxel diorama village that demonstrates:
  - zoom-dependent rendering;
  - one opened building at a time, with a roof and wall cutaway;
  - a much darker night;
  - magical item auras;
  - a diorama-style interface;
  - a measured performance investigation.

  Write-up: [`docs/PILOT_002.md`](docs/PILOT_002.md). Stills: [`screenshots/pilot002/`](screenshots/pilot002/). Its village, names and cast are placeholders, not canon.
- **Pilot 001: The Art of Ash.** One workshop in two directions, stylized 3D and detailed voxel. Assessment: [`docs/ASSESSMENT.md`](docs/ASSESSMENT.md). Voxel was then selected; the stylized direction is historical.

> The people's "life" in the pilots and in Operation 003 exists only for presentation. It is not the game's simulation.

## Operation 003 — Beneath the Surface

**Running (Windows).** Unzip [`dist/EmberAsh3D_ArtOfAsh_windows.zip`](dist/EmberAsh3D_ArtOfAsh_windows.zip) and run `EmberAsh3D_ArtOfAsh.exe`. It needs a Vulkan-capable GPU (Forward+). Since Operation 004 the first start shows the first district after a few seconds and voxelises the rest in the background (a minute or two on four cores; districts visited before that bake on demand, with progress under the map); later starts load the disk cache.

Options (after `--`): `--district=market|lantern|ironhand|harbour`, `--select=<building id>`, `--floor=<k>`, `--under`, `--form=necro`, `--night`, `--no-ui`, `--no-tilt`, `--cold`, `--pilot001`, `--pilot002`.

| Input | Action |
|---|---|
| Click a building | open it, if it is an establishment or an open residence (private houses stay closed) |
| **Page Up / Page Down**, floor buttons | change floor in a multi-storey building |
| **Esc** | step back: floor → building → district overview; from the Underforge, back to the surface. At the top level (camera at rest): pause and open the settings |
| **1**–**4**, the map | travel to a district; panning past an edge also travels |
| Click the thicket by the pond, **G** | go below to the Underforge, or back up |
| **F** | change Brannoc's form (demo control, no rules) |
| Wheel / **Z** **X** | zoom (zooming in on a building opens it; zooming out closes it) |
| Right-drag / **Q** **E** | turn and tilt |
| Middle-drag / **W** **A** **S** **D** | pan |
| Click a person | who they are and what they are doing |
| **N** | day ↔ night |
| **T** | tilt-shift |
| **H** | hide the interface |
| **Space** | pause life |
| **F3** | developer performance overlay (frame time, draw calls, memory, nodes, the last district load, cache statistics); saved |
| **F12** | screenshot |

**Keyboard-only test mode** (playtesting utility for sessions without mouse capture, e.g. a cloud PC in a browser). Switch it on in the Esc settings panel; it is saved. Arrows look (adjustable sensitivity), **F** acts on what is aimed at, **Q / Shift+Q** aim at the next / previous target, **B** transforms, **Tab / Shift+Tab / Enter** work the interface, **Esc** backs out or pauses. Full layout and conflict notes: [`docs/KEYBOARD_TEST_MODE.md`](docs/KEYBOARD_TEST_MODE.md).

**Tools** (development only, not exported):

```
godot --headless --path . -s tools/test_keyboard.gd
tools/xrun.sh 1600x900 -s tools/capture_town.gd -- --out=screenshots/op003 --set=all
tools/xrun.sh 1280x720 -s tools/bench_town.gd -- --out=docs/bench/op003_software.md
godot --headless --path . -s tools/inventory_town.gd
godot --headless --path . -s tools/test_gait.gd
```

## Pilot 002 — voxel village ("Ashford", placeholder, historical)

**Running (Windows).** Unzip [`dist/EmberAsh3D_ArtOfAsh_windows.zip`](dist/EmberAsh3D_ArtOfAsh_windows.zip) and run `EmberAsh3D_ArtOfAsh.exe -- --pilot002`. It needs a Vulkan-capable GPU (Forward+).

The first start voxelises the village on all CPU cores and caches the meshes in the user folder, so later starts load them instead. Options (after `--`):

- `--scenario=workshop|small|village|settlement|stress`
- `--night`
- `--select=smithy|tavern|…`
- `--no-ui`
- `--no-tilt`
- `--cold`
- `--pilot001`

| Input | Action |
|---|---|
| Click a building | open it: the roof lifts, camera-side walls cut away, the interior is built and lit |
| **Esc** | close it and return to the overview |
| Wheel / **Z** **X** | zoom (zooming in on a building opens it; zooming out closes it) |
| Right-drag / **Q** **E** | turn and tilt |
| Middle-drag / **W** **A** **S** **D** | pan |
| Click a person | name, role and kit, with enchantments shown |
| **N** | day ↔ night |
| **T** | tilt-shift |
| **H** | hide the interface |
| **R** | reset |
| **Space** | pause life |
| **F12** | screenshot |

**What is implemented, partial or only proposed** is tabulated at the top of [`docs/PILOT_002.md`](docs/PILOT_002.md). The same document explains:

- zoom-dependent rendering and how its thresholds were measured;
- building selection and the interior rules;
- overview mode;
- magic effects;
- night lighting;
- the diorama approach;
- performance findings;
- known limitations;
- the recommended next step.

**New code:**

- `src/village/` (village, buildings, people, lighting, HUD, main);
- `src/voxel/vox_bake.gd` (threaded, cached baking);
- `src/recipes/buildings.gd` and `src/recipes/village_props.gd`;
- the enchantment additions in `src/recipes/equipment.gd`.

**Tools** (development only, not exported):

```
tools/xrun.sh 1280x720 -s tools/capture_village.gd -- --out=screenshots/pilot002
tools/xrun.sh 1280x720 -s tools/bench_village.gd -- --scenario=village --no-tilt --no-ui --out=docs/bench --toggles --lodtest
```

## Pilot 001 — The Art of Ash: one workshop, two directions (historical)

A standalone Godot 4.7 project that renders **one blacksmith's workshop in two
visual directions** inside a single executable:

- **Direction A — Stylized 3D.** Smooth bevelled geometry with procedural surface shading.
- **Direction B — Detailed Voxel.** The same objects voxelised at 1/48–1/24 m, with baked occlusion and bevelled voxels.

Both directions are built at start-up from the same data: the same
furniture recipes, the same eight characters with the same equipment, the same
animation, lights, effects and camera. Switching direction keeps the camera,
the time of day and every character's pose. Only the geometry changes.

> This is an exploratory visual pilot. It does not authorise converting Ember & Ash,
> and no production gameplay system is migrated or duplicated here. The
> simulation is a small, presentation-only "life" loop: walk, work, browse and try on.

The comparative assessment is in [`docs/ASSESSMENT.md`](docs/ASSESSMENT.md).
Screenshots are in [`screenshots/`](screenshots/), and asset licensing is in
[`docs/ASSET_LICENSING.md`](docs/ASSET_LICENSING.md).

### Running

- **Windows:** run `EmberAsh3D_ArtOfAsh.exe -- --pilot001` from the build above. It needs a
  Vulkan-capable GPU (Forward+ renderer).
- **Editor (any OS):** open the folder in Godot **4.7.x** and press F5.
- Command-line options (after `--`): `--style=vox`, `--night`, `--no-ui`, `--no-tilt`.

Direction A appears after about 1–2 s of building. Direction B builds
in the background, with progress shown at the bottom of the screen. Both then stay in memory,
so switching is instant.

### Controls

| Input | Action |
|---|---|
| **Tab** / **1** / **2** | switch direction (same view, same moment) |
| **N** | day ↔ night (animated blend) |
| **T** | tilt-shift depth of field on or off |
| Mouse wheel / **Z** **X** | zoom |
| Right-drag / **Q** **E** | rotate and tilt |
| Middle-drag / **W** **A** **S** **D** | pan |
| **R** | reset the view |
| Click a character / **C** | select a character |
| ‹ › on the character card | change the selected character's weapon, off-hand, helmet, armour, cloak or back item |
| **K** | random kit for the selected character |
| **F** | camera follows the selected character |
| **Space** | pause or resume the simulation |
| **H** | hide the interface |
| **F12** | screenshot (saved to `user://`) |

### Project structure

```
project.godot            Forward+, shadow atlases, shader globals (forge_heat, lamp_glow)
export_presets.cfg       Windows Desktop (x86_64, embedded pck)
src/main/                main.tscn + main.gd: wires everything, input, style switching
src/core/
  demo_data.gd           THE shared data: room, lights, FX points, furniture layout,
                         cast (looks copied from Ember & Ash characters.json), items
  parts.gd               shape-part vocabulary (box, cyl, ellipsoid, lathe, limb, torus,
                         extrusion, blade) - the "recipe" language both builders read
  palette.gd             Ink & Parchment / Gothic Noir UI tokens + material table
  sim.gd, anim.gd        shared life: A* navigation, points of interest, activities,
                         procedural animation poses for the shared rig
  rig.gd                 bone hierarchy from body dimensions; meshes attached per bone,
                         in layers (body + one layer per equipment slot)
  style.gd               a visual direction: turns parts into meshes, FX into particles
  diorama.gd             builds the workshop for one style; cut-away walls; sparks
  lighting.gd            shared day/night rig, fire flicker, strike flash, tilt-shift
  camera_rig.gd          elevated orbit camera
src/recipes/
  props.gd               34 furniture / architecture recipes (seeded variation)
  body.gd                parametric bodies: 6 builds x sex, hair, beards, faces
  equipment.gd           weapons, shields, helmets, armour, cloaks, packs
src/style3d/             Direction A: Mesh3DBuilder (bevelled meshes) + materials
src/voxel/               Direction B: Voxelizer (parts -> voxels), VoxelMesher (hidden-face
                         culling, baked AO; adapted from VoxelRacing)
src/ui/hud.gd            Ink & Parchment interface (fonts from Ember & Ash, OFL)
shaders/                 stylized_surface (A), voxel_surface (B), particle shaders
tools/                   development-only scripts, excluded from the export
  xrun.sh                headless Vulkan (Xvfb + lavapipe) runner
  capture.gd             renders the comparison screenshots
  profile_build.gd       times recipe -> mesh for both directions
  primitive_test.gd      renders every part type in both builders
```

### How the assets are generated

No meshes, textures or models are imported. Every visible object is a **recipe**:
a GDScript function that returns a list of shape parts (`P.box`, `P.lathe`,
`P.limb`, ...), each with a material name and a colour. For example,
`Props.barrel()` returns the staves, hoops and lid. A seed varies size, wear and
colour, so one recipe gives many distinct barrels.

The same parts list then goes to one of two builders:

- **A — `Mesh3DBuilder`** writes bevelled triangle meshes, one surface per
  material. A part-local "grain" coordinate is written to `CUSTOM0`. The single
  `stylized_surface` shader uses it to paint wood grain, stone, cloth weave,
  hammered metal, leather and so on procedurally, with bump and rim light.
- **B — `Voxelizer`** samples the same parts into a voxel grid (1/48 m for
  characters and equipment, 1/40 m for props, 1/32–1/12 m for architecture). It
  applies material-aware colour noise, and `VoxelMesher` emits culled faces
  with baked corner occlusion and a per-voxel bevel.

Characters use one **shared rig** generated from body dimensions. Equipment
recipes are written against that rig (`Equipment.wear_parts(item, dims, look)`),
so any item fits any of the 12 body variants without per-combination modelling.
Changing an item rebuilds only that slot's layer. Animation is procedural and
shared by every body and both directions.

Making screenshots (Linux, headless):

```
cd tools && ./xrun.sh 1600x900 -s tools/capture.gd -- --out=../screenshots
```

Exporting the Windows build:

```
godot --headless --export-release "Windows Desktop" build/windows/EmberAsh3D_ArtOfAsh.exe
```

### Reference repositories

DNDBlacksmith (Ember & Ash), VoxelRacing, SirensWentQuiet, SirenVoxelLibrary and
HorrorHospital were consulted **read-only** as technical references. What was
reused, and from where, is listed in `docs/ASSESSMENT.md` §9.
