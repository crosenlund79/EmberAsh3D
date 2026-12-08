# Asset licensing (Pilots 001–002, Operation 003)

**No third-party art assets are used.** No asset packs were purchased or
downloaded, and no paid services or generation credits were spent.

| Asset | Source | Licence |
|---|---|---|
| All 3D geometry: architecture, furniture, characters, equipment | Procedural GDScript recipes written for this pilot (`src/recipes/`) | Project-owned |
| All surface detail (wood grain, stone, cloth, metal, leather and so on) | Procedural shaders written for this pilot (`shaders/`) | Project-owned |
| All voxel models | Generated at runtime from the same recipes (`src/voxel/`) | Project-owned |
| Particles (fire, embers, smoke, sparks, haze) | Godot `GPUParticles3D` with project shaders | Project-owned |
| Fonts: IM Fell English (regular, italic, SC), EB Garamond (400, 400 italic, 600), Grenze 800, Grenze Gotisch 800 | Copied as woff2 from Ember & Ash (DNDBlacksmith) `assets/fonts`, which bundles them from Google Fonts / Fontsource | SIL Open Font License 1.1. The licence texts ship next to the fonts in `assets/fonts/OFL-*.txt` |
| Character "looks" (build, hair, beard, colours, extras) and item names | Data copied from Ember & Ash `game/data/characters.json` and `items.json` | Same owner as this project |
| Voxel meshing and colour-hash technique | Adapted from VoxelRacing (`VoxelMesher`, `hash3`) | Same owner as this project |
| Engine | Godot 4.7.2 | MIT |

Audio (Operation 003; Pilots 001 and 002 are silent):

| Asset | Source | Licence |
|---|---|---|
| Ambience loops `assets/audio/amb/{harbour,pond,tavern,village_day,village_night,workshop}_loop.ogg` and effects `assets/audio/sfx/*.wav` | Copied from Ember & Ash (DNDBlacksmith) `game/assets/audio`, where they are **synthesised from scratch** by the project's own `game/tools/audio/make_audio.py` (numpy only, no samples). Loops converted from WAV to Ogg Vorbis with ffmpeg. | Same owner as this project |
| `assets/audio/amb/underforge_loop.ogg`, `furnace_loop.ogg` | Synthesised for Operation 003 by `tools/audio/synth_underforge.py` (numpy only) | Project-owned |

No paid service, voice generation or generation credits (ElevenLabs, Suno or other) were used. The inner voices are text only.

If commercial packs are adopted later (see `docs/ASSESSMENT.md` §4), each pack's
licence must be checked for redistribution in a compiled game, modification and
derivative works, and seat or team limits before import.
