# The Art of Ash — Visual Exploration Pilot 001: Assessment

> **Historical document (Pilot 001, December 2026).** It is kept as the record of how the visual direction was chosen. The Game Design Constitution ([`GAME_DESIGN.md`](GAME_DESIGN.md)) now governs. Where the two differ, the constitution wins:
>
> - **§12 Recommendation is superseded in part.** Detailed voxel (Direction B) is now the **selected** direction (constitution §10). Keeping Direction A alive and "Pilot 002-A" (a licensed stylized character pack) are no longer pursued. Direction A code stays only as a historical comparison.
> - **§1.1 and §10 are superseded.** The legacy rule that Gothic Noir only "seasons" the night and is "never horror-dark" is no longer fixed. The constitution asks for a genuinely dark night and a menacing (not cartoonish) dark persona and Underforge. Ink & Parchment / Gothic Noir is a compatible direction to explore.
> - **§1.3 and §8 are superseded.** Legacy systems will not "survive unchanged". The premise changed, so each system must be reconciled before porting. See [`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md).
> - EmberAsh3D is now the active development repository, not a side pilot.

> This is an exploratory visual pilot. It does not authorise converting Ember & Ash.
> Nothing in Ember & Ash (DNDBlacksmith) or its roadmap was changed. All reference
> repositories were read, never written.

Legend used throughout:
- **[D] demonstrated:** running in this pilot, visible in the build or screenshots, or measured.
- **[T] theoretical:** an extrapolation or a production assumption that this pilot did not prove.

---

## 1. Initial assessment of Ember & Ash as it is today

Sources: the DNDBlacksmith repository (read-only), mainly `game/docs/TECHNICAL.md`,
`game/README.md`, `game/tools/art/`, `game/data/` and the decision register.

### 1.1 Visual identity

- 2D, straight top-down, Godot 4.3 on the GL Compatibility renderer.
- All art is code-generated vector art. Python writes SVG, headless Chromium renders
  it, and it is downsampled to exact size. There are about 37 generators in
  `game/tools/art/`, which produce about 1,800 sprite and import files.
- Characters are drawn as tabletop miniatures on a base: 6×4 sheets of 128 px cells,
  4 facings, idle plus walk.
- The UI identity is fixed by decision HA-001: **80% Ink & Parchment / 20% Gothic Noir**.
  Gothic Noir is reserved for forge glow, night, magic and soot, and never becomes horror-dark.

The pilot keeps that identity in both directions [D]:
- The palette tokens (ink, rubric, gilt, paper, ember, soot) are copied from Ember & Ash.
- The fonts are the same: IM Fell English, EB Garamond, Grenze, Grenze Gotisch.
- The HUD uses parchment cards with gilt rules.
- The night is Gothic Noir: forge, lanterns and moonlight.
- The tabletop-miniature idea becomes a literal diorama on a base slab, with tilt-shift depth of field.

### 1.2 Separation between simulation and presentation

Ember & Ash is already well separated:
- All state lives in `Game.state`, built only from Dictionaries, Arrays and scalars, and saved straight to JSON.
- About 57 systems in `scripts/systems/` are static or RefCounted logic over that state.
- `scripts/world/` and `scripts/ui/` only display the state and react through the `Events` bus.
- "The world never drives the simulation."

That separation is the single most important fact for any visual conversion.

### 1.3 What could survive a visual conversion unchanged

| Layer | Survives? | Notes |
|---|---|---|
| `scripts/systems/*` (economy, crafting, quests, lore, time) | **Yes** | Pure logic over `Game.state` |
| `data/*.json`: 52 characters, 165 items, 95 recipes, 201 props | **Yes** | The pilot reads the `look` spec unchanged [D] |
| Saves, Settings, DB, Events, Log autoloads | **Yes** | |
| UI screens (Control nodes) | **Mostly** | Control UI overlays a 3D viewport unchanged. Only screens that embed world sprites need new portraits or renders |
| `Assets` override contract (`template_*` PNG) | **Partly** | Still valid for 2D UI art. 3D or voxel needs a new override format (glTF or .vox) |
| `scripts/world/*` (2D world view) | **No** | Replaced by a 3D diorama such as `Diorama` in this pilot |
| Sprite generators (`tools/art`) | **No** for the world. **Yes** for icons and UI | |
| Minigame visuals | **Case by case** | Their logic survives |
| Renderer and engine version | **Upgrade** | Compatibility → Forward+ (or Mobile), and Godot 4.3 → 4.7 |

### 1.4 Asset production options considered

- Modular environments: wall segments, floor tiles and furniture recipes.
- Reusable rigs: one bone hierarchy for every body.
- Interchangeable equipment: slots bound to bones.
- Procedural generation: seeded recipes.
- Commercial asset packs (§4).

The pilot implements the first four procedurally, for both directions, from one source.

---

## 2. What the pilot contains

- **One executable, two directions.** Switching (Tab, 1, 2) keeps the camera, time of day
  and every character's pose. Both dioramas stay in memory [D].
- **The same data for both.** `DemoData` describes the room, the lights, effect
  points, 45 layout entries (34 recipe types), 8 characters and 45 items. The prop recipes
  and the body and equipment recipes are written **once** as shape parts. Two builders
  turn them into either bevelled meshes with procedural shading (A) or voxels (B) [D].
- **The workshop.**
  - Half-timbered walls with stone plinths, windows and a door.
  - A forge with a hood and chimney, bellows, anvil, quench trough, coal bin and firewood.
  - A tool wall, grindstone, workbench, shelves with books and bottles, stools and barrels.
  - Crates, sacks, a weapon rack, armour stands, a display table, a weapon barrel and a shield rack.
  - A counter with scales and coins, and a rug.
  - Hanging lanterns, a street with cobbles, a street lamp, a shop sign and grass [D].
- **The people.** Eight characters, all with looks taken from `characters.json`:
  - the smith at the anvil;
  - the hireling at the grindstone;
  - six adventurers who browse, inspect armour, try weapons from the displays, talk at
    the counter, watch the smith, or leave and come back with new kit.

  The builds are human, female human, slim elf, dwarf, half-orc and halfling [D].
- **Life.**
  - Walking with A* navigation, plus idle, hammering, heating, grinding, inspecting,
    trying, talking and watching.
  - Hammer strikes trigger sparks and a light flash [D].
- **Atmosphere.**
  - Glowing, flickering forge, embers, smoke from the chimney, room-confined volumetric haze.
  - Sun shafts through the windows, SSAO and SSIL, soft shadows, filmic tonemapping.
  - An animated day/night blend, tilt-shift [D].
- **Camera.** Elevated orbit with zoom, rotation, tilt, pan, follow and reset. Walls between
  the camera and the room cut away but keep casting shadows [D].
- **Equipment.** Six slots: head, body, main hand, off hand, back and cloak. Any item can be
  put on any character from the character card (‹ ›), or with "Random kit" [D].

---

## 3. Visual quality and identity

See `screenshots/`. Pairs share camera, moment and light: `NN_name_A_3d.png` and `NN_name_B_voxel.png`.

**Direction A — Stylized 3D** [D]
- Strengths:
  - Clean, readable silhouettes.
  - Procedural materials give wood grain, brick and stone relief, hammered metal and
    cloth without a single texture.
  - Light behaves "physically": the forge rim-lights faces and metal glints.
  - At a distance it reads as a warm, lived-in miniature.
- Weaknesses:
  - Up close, characters built from primitives look like **articulated wooden
    figurines**: rigid limb segments, no skin deformation, simple faces.
  - Charming and on-theme for a tabletop miniature, but below the "expressive,
    distinctive characters" bar of a commercial stylized-3D game.
  - Reaching that bar needs sculpted, skinned characters (§4). The procedural
    approach demonstrated here does not get there by itself.
  - Large flat surfaces (plaster, floor) look slightly CG-clean.

**Direction B — Detailed Voxel** [D]
- Strengths:
  - At 1/48 m (characters) to 1/24 m (walls), with bevels only on true corners and
    baked AO, it reads as **handcrafted voxel miniatures**, not as Minecraft.
  - Silhouettes stay recognisable: hammer, tongs, helmets, staffs and the lute all read.
  - The voxel quantisation hides the procedural simplicity of the recipes. A primitive
    that looks plain as a smooth mesh looks deliberate as voxels.
  - Per-voxel colour variation gives texture "for free".
  - Fire and embers as glowing cubes are distinctive.
- Weaknesses:
  - Faces carry less detail at 1/48 m (eyes are 1–2 voxels).
  - Thin items (blades, bowstrings) quantise to 1–2 voxels.
  - Very close views show stair-stepping on curved objects such as barrels and helmets.
  - The medium itself carries a genre association that the art direction must keep
    working against.

**Identity**
- Both directions carry the Ink & Parchment UI and the Gothic Noir night equally well,
  because the UI and lighting are shared [D].
- A feels closer to "painted tabletop miniature".
- B feels closer to "crafted diorama / model railway".
- Neither loses the grounded medieval-fantasy feel.

---

## 4. Asset production workload

| | Direction A (stylized 3D) | Direction B (detailed voxel) |
|---|---|---|
| Pilot method | Code recipes → bevelled meshes + procedural shader [D] | Same recipes → voxeliser [D] |
| Pilot cost per prop | One recipe of 20–80 lines (~0.5–2 h with iteration) [D] | **The same recipe, zero extra work** [D] |
| Production quality, props | Recipes are fine for architecture and furniture. Hero props need modelling and texturing (Blender), ~2–6 h each, or commercial packs [T] | Recipes plus hand touch-up in MagicaVoxel (`sirenvoxellibrary` rules already exist), ~1–3 h each [T] |
| Production quality, characters | Sculpt, retopology, UVs, skinning and texturing per body type: days per base body. Equipment needs fitting per body or a blend-shape strategy [T] | Voxel bodies plus layered equipment voxels: hours per item. Fitting is automatic per bone [D for the pilot level] |
| Commercial packs | Plentiful (modular medieval interiors, low-poly fantasy characters). The style must be unified (shader, palette), and each licence checked [T] | Fewer packs, mostly coarse (Minecraft-scale). Packs at 1/48 m are rare [T] |
| Ember & Ash fit | Breaks with the code-generated art culture | **Continues it**: art from code, plus small hand edits [T] |

Environmental variation (seasons, wear, soot, weather) is a shader or colour change in
both directions (the plaster soot gradient and the stone colour jitter, for instance) [D].
In B it can also change the voxels themselves (chipped stone, snow on ledges) [T].

---

## 5. Character and equipment scalability

Measured on this container's CPU (no GPU), single thread, GDScript [D]:

| | A | B |
|---|---|---|
| Body variants available | 6 builds × 2 sexes = 12, from one parametric recipe | same 12 |
| Items | 45 across 6 slots | same 45 |
| Every item fitted to every body variant (540 fits) | **0.67 s** (1.2 ms per fit) | **8.4 s** (15.5 ms per fit) |
| Cast of 8 (bodies + current kit) | 0.12 s, 224k triangles | 1.1 s, 225k triangles |
| Changing one slot at runtime | Rebuilds that slot only; imperceptible | Rebuilds that slot only; one frame hitch (~15–60 ms) the first time an item meets a body, then cached |

- No item is modelled per combination. Equipment recipes read the body dimensions
  (shoulder width, girth, limb lengths, head size) and are bound to bones [D].
- The same approach in production [T]:
  - A: skinned base meshes with equipment authored against a shared skeleton, plus
    blend shapes or "shrink-wrap" for body types. That is standard practice but labour-intensive.
  - B: voxel equipment layered on the voxel body. Clipping is easy to resolve by
    priority (an armour voxel replaces a body voxel), which this pilot does not do yet.
- Known gaps [D]:
  - Some interpenetration remains (cloak and legs while walking, robe and legs).
  - Helmets ignore hair volume.

---

## 6. Animation scalability

- The pilot uses one shared rig (hips, spine, head, cape, 3 bones per limb) built from
  body dimensions. Its poses are procedural functions of time:
  walk, idle, hammer, heat, grind, inspect, try, talk, watch [D].
- All 12 body variants and both directions use the same code [D].
- Animation cost does not grow with the number of characters or items [D].
- **B is naturally suited** to rigid per-bone segments. Voxel characters are expected
  to articulate like figurines, and this is how most voxel games animate [D/T].
- **A exposes the limitation.** Smooth characters with rigid segments look like
  wooden figurines. Production A needs skinned meshes, so `Skeleton3D` plus authored or
  motion-captured clips. Retargeting across body types is supported by Godot 4
  (`SkeletonProfileHumanoid`), but every new action becomes an authored asset [T].
- The procedural poses here would remain useful as layers: look-at, breathing,
  hammer timing synchronised to the simulation [T].

---

## 7. Rendering performance

Only a **software** Vulkan rasteriser (lavapipe) is available in this environment, so
absolute frame times are **not** representative of a GPU. The A/B ratio is meaningful.

Measured with `tools/bench.gd` at 1280×720, overview camera, both dioramas resident, average of two runs [D]:

| | A day | B day | A night | B night |
|---|---|---|---|---|
| Frame time on the **software** rasteriser | 1.78 s | 2.63 s | 1.65 s | 2.57 s |
| Relative cost | 1.0 | **≈1.5×** | 1.0 | **≈1.55×** |
| Draw calls per frame (including shadow passes) | ~3,150 | ~1,480 | ~3,240 | ~1,460 |
| Primitives per frame (including shadow passes) | 8.5 M | 14.4 M | 8.6 M | 14.4 M |

- Video memory with both dioramas loaded: 669 MB, including shadow atlases.
- Static (CPU) memory: 67 MB.
- Primitives per frame are about 9× the scene triangle count. Three shadowed omni
  lights render the scene into cube shadow maps, so on a GPU the shadow passes, not
  the voxel count, are the first optimisation target in both directions: fewer shadowed
  lights, static shadow baking, `shadow_mode` per mesh [T].
- B issues **half the draw calls**, because each voxel model is a single surface, but
  ~1.7× the primitives.
- Neither figure says anything about frame rate on real hardware. A modern discrete
  GPU renders ~15 M primitives per frame comfortably. Integrated GPUs would need the
  optimisations below [T].

- Scene geometry [D]:
  - A: 0.95 M triangles, about 2,350 shape parts. Cobbles alone are 118k.
  - B: 1.55 M triangles. Large architecture dominates: each wall section is 87–126k,
    the floor 157k, the base slab 108k.
- B's mesher culls hidden faces but **does not merge coplanar faces yet**.
  - Greedy meshing (as VoxelRacing's track mesher does) typically cuts voxel triangle
    counts by 5–20× on flat architecture.
  - Distant LOD (a 2× coarser voxel grid) would do the same for props [T].
- Build time at start-up, same CPU, GDScript [D]:
  - Props: A 0.4 s, B 5.4 s.
  - Whole diorama in-app: A 4.7–7.9 s, B 75–100 s. B is built in the background while
    A is already on screen, competing with software rendering here, so on a real GPU
    machine expect roughly 6–10 s [T].
- In production, voxel models would be baked offline into mesh resources: 0 s at run
  time, larger download [T]. The equivalent for A is ordinary imported meshes.
- Draw calls are low in both. A uses one surface per material per object. B uses one
  surface per object, with a shared material for all voxels [D].

---

## 8. Migration complexity

Both directions share most of the migration. That cost is independent of style [T]:

1. Upgrade Godot 4.3 → 4.7 and move from Compatibility to Forward+.
   - Ember & Ash is low-end friendly today; Forward+ raises the hardware bar.
     The Mobile renderer is the fallback.
2. Replace `scripts/world/*` with a 3D view that subscribes to the same `Events`.
   `Diorama` and `Sim` in this pilot sketch that layer. The pilot's own `Sim` is a demo
   loop, **not** a port of Ember & Ash systems.
3. Map world positions from 2D tiles to metres. Bring camera, picking and interaction to 3D.
4. Rework UI screens that embed world sprites (portraits, item icons). Icons could stay 2D.
5. Replace the asset override contract (`template_*` PNG) with a 3D equivalent.

Style-specific work [T]:
- **A:** a 3D character pipeline (DCC tools, skinning, animation library); 201 props
  as models or recipes; 165 items as models; equipment fitting. **High.**
- **B:** voxel recipes and hand-edited `.vox` for 201 props and 165 items; a
  voxel character kit; offline bake step; greedy meshing and LOD. **Medium to high**,
  more automatable.

---

## 9. Long-term maintainability

[D] for this pilot's architecture, [T] for extrapolation:

- **Recipes as code.** Diff-able, reviewable and seedable, and art variations come from
  data. This fits Ember & Ash's culture of generators and JSON.
  - Risk: art direction lives in code, so non-programmer artists need tools such as a
    recipe viewer, which the pilot does not have.
- **Shared rig plus procedural animation.** One file to maintain.
  - For A it does not scale to production quality without a skinned pipeline.
  - For B it can remain the production solution.
- **Two builders from one data source.** The cost of keeping both directions alive was
  small here: two builders, about 700 lines total. A hybrid stays cheap as long as the
  recipe vocabulary is shared.
- **B's toolchain is smaller.** Godot, MagicaVoxel and scripts.
  A's is Godot, Blender, a texturing tool, rigging and animation.

---

## 10. Techniques reused from the reference repositories

| Source (read-only) | Reused in the pilot |
|---|---|
| **DNDBlacksmith / Ember & Ash** | Palette tokens and Ink & Parchment / Gothic Noir rules; fonts (OFL); character `look` spec copied from `characters.json`; item ids and names from `items.json`; the simulation/presentation separation principle |
| **VoxelRacing** | `VoxelMesher`: face-culled quads, 0fps vertex AO in COLOR.a, AO-aware quad diagonal flip. Also the `hash3` colour jitter, the voxel shader bevel that fades with screen size, the tilt-shift/miniature idea, Xvfb headless capture tooling, and the time-sliced build. Here it is extended with bevels on true corners only and glow voxel kinds |
| **SirensWentQuiet** | Origin of the voxel surface shader and mesher lineage, via VoxelRacing. The checked-out repository contains no engine code, only a font and audio |
| **SirenVoxelLibrary** | Art-bible rules (real-world metres, per-model voxel size, mild painted AO, a reference figure for scale) shaped the voxel-size choices. Its `.vox` + `model.json` format is the natural production path for hand-edited B assets [T]. The library holds no models yet |
| **HorrorHospital** | A Godot/Claude starter template with no 3D code yet. Its modular `src/<module>/` layout and thin scene nodes guided the project structure |

No system was imported wholesale. Only the voxel mesher was adapted, as one file.

---

## 11. Known limitations

- Characters are procedural primitives. Faces are simple, there is no skin
  deformation, and there is some clothing interpenetration. In A this is the biggest
  quality gap [D].
- Animation is procedural and limited to the listed actions. There is no
  blending between authored clips and no IK. The hammer does not truly contact the work
  piece in every frame [D].
- B has no greedy meshing or LOD, so the triangle count is high. B also builds at
  run time, roughly 5–10 s on a normal CPU [D].
- Rendering performance was measured only on a software rasteriser. **There is no real GPU
  frame-rate figure** [D].
- The Windows build was exported but could not be launched here (Linux container).
  The exported pack was run headless for 2,000 frames without errors [D].
- No audio. The ElevenLabs connector was not used, to avoid spending credits.
- The inspiration screenshot mentioned in the brief was not attached and was not
  available. The A direction was interpreted from the written description.
- No third-party or commercial assets were evaluated hands-on (§4 is desk research).

---

## 12. Recommendation

**Recommended for further exploration: Direction B (detailed voxel), as a
voxel-world / smooth-lighting hybrid. Keep the shared recipe/data architecture so
Direction A remains a cheap comparison while the decision matures.**

Reasoning:

1. **Production fit.** Ember & Ash's art is generated from code. B continues that,
   and the same recipes reached a coherent look with no extra art effort [D].
   A reaches a coherent *environment* the same way. Its *characters*, which matter most
   for "expressive, distinctive", need a skinned-mesh pipeline the project does not have [T].
2. **Equipment and body variety.** Both directions fitted every item to every body
   automatically [D]. In production, B keeps that property with little effort, while A
   needs per-body fitting work [T].
3. **Animation.** Rigid per-bone procedural animation is idiomatic for voxels and looks
   like a cheap shortcut on smooth figures [D/T].
4. **The risk B must manage is the "Minecraft" association.** The pilot shows it can be
   held off: fine voxel sizes, bevels only on true corners, baked AO, per-voxel material
   variation, and above all the shared warm lighting, haze, glow and tilt-shift [D].
   Faces and thin weapons at 1/48 m remain the weak point. A finer character grid
   (1/64 m), or hand-edited heads, should be tested next [T].
5. **The hybrid.** Voxel geometry, with lighting, particles, haze and UI shared exactly
   as in this pilot [D]. Smooth FX (fire light, sparks, fog) already make B look richer
   than a pure voxel engine would.

This is **not** a conclusion that B is better-looking in absolute terms. With a funded
character art pipeline (artists or commercial packs), A has the higher ceiling for
expressive characters. Suggested next steps before any decision:

- **Pilot 002-B:** greedy meshing, offline bake, a 1/64 m character test and two
  hand-edited `.vox` hero props, all measured on a real GPU.
- **Pilot 002-A:** one licensed modular medieval character pack (licence verified, with
  approval for any cost), restyled with this pilot's shader and lighting. The question is
  whether a bought base can reach the Ember & Ash identity.
- In both: a real-GPU benchmark on minimum-spec hardware.
