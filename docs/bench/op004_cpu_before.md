# Main-thread frame times: before Operation 004 (Operation 003 code, warm disk cache)

Produced by `tools/perf_town.gd` (`godot --headless --path . -s tools/perf_town.gd -- --out=docs/bench/op004_cpu_before.md`). Headless: the renderer is a dummy, so a frame is the main thread's own work only (scripts, scene tree, disk loading, mesh creation), no GPU. 4 CPU cores. Frame times in ms. The idle sleep between frames is switched off, so the median frame is the steady per-frame work. Static memory under the dummy renderer includes mesh data that a GPU renderer keeps in video memory, so use it for trends only.

| Scenario | Duration ms | Frames | Max frame | p95 | Median | Frames > 50 ms | > 100 ms | Nodes | Static mem MB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| start-up to first view | 5240 | 0 | 0.0 | 0.0 | 0.0 | 0 | 0 | 900 | 934 | bake: mem 13 disk 1244 built 0 |
| start-up, rest of loading | 47 | 10 | 13.8 | 13.8 | 2.5 | 0 | 0 | 900 | 937 | bake: mem 13 disk 1244 built 0 |
| idle 240 frames, ironhand overview | 588 | 240 | 4.4 | 2.9 | 2.4 | 0 | 0 | 900 | 937 |  |
| first visit: market | 3397 | 396 | 2309.1 | 4.1 | 2.5 | 1 | 1 | 974 | 1102 | bake: mem 57 disk 1372 built 0 |
| first visit: lantern | 4253 | 408 | 3132.4 | 4.1 | 2.4 | 1 | 1 | 1041 | 1122 | bake: mem 99 disk 1508 built 0 |
| first visit: harbour | 3598 | 414 | 2512.5 | 4.0 | 2.4 | 1 | 1 | 1190 | 1015 | bake: mem 140 disk 1679 built 0 |
| idle 240 frames, harbour overview | 679 | 240 | 5.3 | 4.4 | 2.5 | 0 | 0 | 1190 | 1015 |  |
| return visit: ironhand | 2760 | 337 | 1647.6 | 4.1 | 3.4 | 1 | 1 | 1166 | 944 | bake: mem 199 disk 1776 built 0 |
| return visit: market | 3454 | 429 | 2374.5 | 3.0 | 2.4 | 1 | 1 | 1181 | 1107 | bake: mem 263 disk 1884 built 0 |
| rapid switching x12, until settled | 6559 | 801 | 2804.3 | 4.1 | 2.4 | 2 | 2 | 1166 | 944 | now ironhand; bake: mem 385 disk 2104 built 0 |
| open the smithy | 209 | 10 | 187.3 | 187.3 | 2.4 | 1 | 1 | 1309 | 1017 | bake: mem 387 disk 2126 built 0 |
| smithy: floor 1 | 157 | 10 | 136.1 | 136.1 | 2.2 | 1 | 1 | 1188 | 1003 |  |
| smithy: floor 0 again | 207 | 10 | 183.2 | 183.2 | 2.5 | 1 | 1 | 1380 | 1017 |  |
| close the smithy | 27 | 10 | 4.8 | 4.8 | 2.5 | 0 | 0 | 1202 | 945 |  |
| to market for the inn | 3509 | 359 | 2419.2 | 4.4 | 2.7 | 1 | 1 | 1181 | 1108 |  |
| open the inn | 246 | 10 | 221.7 | 221.7 | 2.6 | 1 | 1 | 1209 | 1193 | bake: mem 453 disk 2290 built 0 |
| inn: floor 1 | 315 | 10 | 285.6 | 285.6 | 2.7 | 1 | 1 | 1208 | 1223 |  |
| inn: floor 2 | 266 | 10 | 238.3 | 238.3 | 2.6 | 1 | 1 | 1207 | 1202 |  |
| inn: floor 0 | 221 | 10 | 198.2 | 198.2 | 2.5 | 1 | 1 | 1209 | 1193 |  |
| close the inn | 26 | 10 | 4.4 | 4.4 | 2.4 | 0 | 0 | 1181 | 1108 |  |
| open + close the inn x4 | 1047 | 80 | 215.5 | 198.2 | 2.6 | 4 | 4 | 1181 | 1108 |  |
| night on (120 frames) | 349 | 120 | 6.0 | 4.1 | 2.7 | 0 | 0 | 1181 | 1108 |  |
| idle 240 frames, market night | 693 | 240 | 6.7 | 4.0 | 2.7 | 0 | 0 | 1181 | 1108 |  |
| go below (incl. travel to ironhand) | 5193 | 1310 | 1733.7 | 4.2 | 2.3 | 1 | 1 | 1424 | 946 | bake: mem 528 disk 2512 built 0 |
| idle 240 frames, Underforge | 707 | 240 | 6.6 | 3.9 | 2.7 | 0 | 0 | 1424 | 946 |  |
| come up | 2140 | 803 | 7.5 | 4.0 | 2.4 | 0 | 0 | 1166 | 945 |  |
| soak: 4 x (4 districts, smithy, below) | 74886 | 15429 | 2709.8 | 4.1 | 2.4 | 20 | 20 | 1166 | 946 | bake: mem 1620 disk 4388 built 0 |
| idle 240 frames, after the soak | 647 | 240 | 4.5 | 3.7 | 2.6 | 0 | 0 | 1166 | 945 |  |

VoxBake: { "jobs": 6008, "mem_hits": 1620, "disk_hits": 4388, "built": 0, "build_ms": 0, "load_ms": 60378 }
