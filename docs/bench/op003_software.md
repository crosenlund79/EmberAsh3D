# Operation 003 measurements (software renderer)

> **Software rendering only.** Measured in a cloud container without a GPU, on llvmpipe/lavapipe (Mesa's CPU Vulkan driver). Frame times of 1–3 **seconds** say nothing about real hardware and are only comparable with each other. Triangle counts, draw calls, people counts and memory do transfer. No GPU measurement was possible (roadmap V1).
>
> Produced by `tools/bench_town.gd` (`tools/xrun.sh 1280x720 -s tools/bench_town.gd -- --out=docs/bench/op003_software.md --no-tilt`). The views are visited in order, so the memory column is cumulative. Tilt-shift off. "People not drawn" are simulated but cost nothing to draw (other districts, closed buildings, other floors, the other realm).

Renderer: llvmpipe (LLVM 20.1.2, 256 bits) / Unknown. Resolution (1280.0, 720.0). 30 frames per view.

| View | Triangles (M) | Draw calls | Frame ms (mean) | Frame ms (p95) | People rig | People flipbook | People not drawn | Static mem MB | Video mem MB |
|---|---|---|---|---|---|---|---|---|---|
| ironhand overview, day | 5.92 | 318 | 3125.3 | 3330.4 | 0 | 9 | 100 | 151 | 1162 |
| market overview, day | 5.95 | 289 | 2812.2 | 2952.9 | 0 | 18 | 91 | 152 | 1326 |
| lantern overview, day | 6.29 | 267 | 2921.5 | 3079.0 | 0 | 7 | 102 | 153 | 1346 |
| harbour overview, day | 5.08 | 275 | 2753.5 | 2950.7 | 0 | 15 | 94 | 154 | 1238 |
| harbour street level, day | 5.53 | 289 | 1785.5 | 1899.9 | 3 | 11 | 95 | 154 | 1238 |
| lantern overview, night | 6.26 | 268 | 3027.1 | 3137.2 | 0 | 8 | 101 | 155 | 1350 |
| lantern street level, night | 4.80 | 287 | 1936.6 | 2116.3 | 6 | 3 | 100 | 156 | 1350 |
| inn taproom open, night | 7.54 | 500 | 2347.3 | 2623.5 | 13 | 2 | 94 | 157 | 1563 |
| inn guest rooms (floor 2), night | 5.61 | 170 | 2568.8 | 2714.2 | 8 | 2 | 99 | 157 | 1592 |
| smithy open, day | 5.36 | 457 | 2066.6 | 2210.6 | 8 | 2 | 99 | 157 | 1367 |
| Underforge overview | 4.05 | 337 | 2028.8 | 2141.7 | 8 | 0 | 101 | 157 | 1295 |
| Underforge furnace close | 2.96 | 143 | 1070.7 | 1149.7 | 8 | 0 | 101 | 157 | 1295 |
| ironhand overview, day, after the tour | 5.91 | 314 | 3238.1 | 3358.3 | 0 | 7 | 102 | 157 | 1295 |

VoxBake: { "jobs": 2463, "mem_hits": 512, "disk_hits": 1951, "built": 0, "build_ms": 0, "load_ms": 19257 }

## Video memory before and after the VoxBake cache fix

The first run showed video memory rising with every district and interior visited and never falling: the in-memory mesh cache held every mesh ever loaded. The cache is now weak (a mesh lives while a node uses it; revisits reload from the disk cache). Same tour, same build otherwise. The interrupted first run did not reach the last three views.

| View | Video mem MB, strong cache (before) | Video mem MB, weak cache (after) |
|---|---|---|
| ironhand overview, day | 1159 | 1162 |
| market overview, day | 1721 | 1326 |
| lantern overview, day | 2284 | 1346 |
| harbour overview, day | 2730 | 1238 |
| harbour street level, day | 2730 | 1238 |
| lantern overview, night | 2730 | 1350 |
| lantern street level, night | 2730 | 1350 |
| inn taproom open, night | 2943 | 1563 |
| inn guest rooms (floor 2), night | 3058 | 1592 |
| smithy open, day | 3129 | 1367 |
| Underforge overview | not measured | 1295 |
| Underforge furnace close | not measured | 1295 |
| ironhand overview, day, after the tour | not measured | 1295 |

What stays after the tour is the Underforge (built once and kept, hidden, by design) and the people's meshes.

Warm start (meshes on disk): the first district, the neighbours' far level and all people built in about 5 s here. A cold start, which voxelises everything, took about 140 s on this 4-core container in an earlier measurement during the operation.

