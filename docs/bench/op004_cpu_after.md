# Main-thread frame times: Operation 004 (warm disk cache)

Produced by `tools/perf_town.gd` (`godot --headless --path . -s tools/perf_town.gd -- --out=docs/bench/op004_cpu_after.md`). Headless: the renderer is a dummy, so a frame is the main thread's own work only (scripts, scene tree, disk loading, mesh creation), no GPU. 4 CPU cores. Frame times in ms. The idle sleep between frames is switched off, so the median frame is the steady per-frame work. Static memory under the dummy renderer includes mesh data that a GPU renderer keeps in video memory, so use it for trends only.

| Scenario | Duration ms | Frames | Max frame | p95 | Median | Frames > 50 ms | > 100 ms | Nodes | Static mem MB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| start-up to first view | 1510 | 13586 | 204.3 | 0.1 | 0.0 | 2 | 2 | 532 | 192 | bake: mem 0 disk 1036 built 0; cache 1036 meshes 129 MB |
| start-up, rest of loading | 1193 | 114 | 85.1 | 45.4 | 4.1 | 3 | 0 | 595 | 377 | bake: mem 0 disk 1095 built 0; cache 1095 meshes 291 MB |
| idle 240 frames, ironhand overview | 960 | 240 | 34.7 | 14.7 | 2.7 | 0 | 0 | 595 | 409 |  |
| first visit: market | 1518 | 336 | 21.7 | 11.9 | 2.8 | 0 | 0 | 622 | 723 | bake: mem 14 disk 1220 built 0; cache 1220 meshes 607 MB |
| first visit: lantern | 1546 | 315 | 46.5 | 12.7 | 4.1 | 0 | 0 | 613 | 949 | bake: mem 34 disk 1335 built 0; cache 297 meshes 763 MB |
| first visit: harbour | 1281 | 199 | 91.7 | 12.3 | 4.6 | 1 | 0 | 676 | 936 | bake: mem 46 disk 1486 built 0; cache 327 meshes 753 MB |
| idle 240 frames, harbour overview | 974 | 240 | 9.9 | 5.3 | 4.2 | 0 | 0 | 677 | 936 |  |
| return visit: ironhand | 775 | 223 | 16.4 | 8.6 | 2.8 | 0 | 0 | 596 | 949 | bake: mem 60 disk 1599 built 0; cache 373 meshes 768 MB |
| return visit: market | 1151 | 315 | 18.2 | 8.6 | 2.9 | 0 | 0 | 622 | 949 | bake: mem 74 disk 1724 built 0; cache 381 meshes 766 MB |
| rapid switching x12, until settled | 830 | 212 | 58.3 | 5.9 | 3.0 | 1 | 0 | 595 | 954 | now ironhand; bake: mem 342 disk 1731 built 0; cache 373 meshes 768 MB |
| open the smithy | 157 | 40 | 17.6 | 16.3 | 2.8 | 0 | 0 | 738 | 947 | bake: mem 344 disk 1753 built 0; cache 343 meshes 766 MB |
| smithy: floor 1 | 112 | 33 | 9.6 | 9.1 | 2.6 | 0 | 0 | 617 | 942 |  |
| smithy: floor 0 again | 46 | 10 | 20.5 | 20.5 | 2.7 | 0 | 0 | 774 | 943 |  |
| close the smithy | 30 | 10 | 5.0 | 5.0 | 2.8 | 0 | 0 | 595 | 942 |  |
| to market for the inn | 398 | 138 | 30.7 | 3.5 | 2.6 | 0 | 0 | 622 | 942 |  |
| open the inn | 195 | 35 | 20.5 | 13.8 | 4.3 | 0 | 0 | 650 | 948 | bake: mem 509 disk 1787 built 0; cache 365 meshes 768 MB |
| inn: floor 1 | 189 | 55 | 12.7 | 8.3 | 2.7 | 0 | 0 | 649 | 950 |  |
| inn: floor 2 | 190 | 52 | 17.9 | 9.2 | 2.9 | 0 | 0 | 648 | 945 |  |
| inn: floor 0 | 46 | 10 | 18.7 | 18.7 | 3.1 | 0 | 0 | 650 | 945 |  |
| close the inn | 32 | 10 | 4.8 | 4.8 | 3.0 | 0 | 0 | 622 | 945 |  |
| open + close the inn x4 | 301 | 80 | 18.9 | 17.5 | 2.9 | 0 | 0 | 622 | 945 |  |
| night on (120 frames) | 472 | 120 | 7.9 | 5.1 | 4.1 | 0 | 0 | 622 | 946 |  |
| idle 240 frames, market night | 950 | 240 | 6.4 | 5.0 | 4.3 | 0 | 0 | 622 | 945 |  |
| go below (incl. travel to ironhand) | 4420 | 1283 | 66.2 | 4.6 | 3.1 | 1 | 0 | 668 | 955 | bake: mem 609 disk 1850 built 1; cache 303 meshes 766 MB |
| idle 240 frames, Underforge | 892 | 240 | 12.9 | 4.6 | 3.9 | 0 | 0 | 668 | 946 |  |
| come up | 2363 | 672 | 26.9 | 4.9 | 2.9 | 0 | 0 | 595 | 953 |  |
| soak: 4 x (4 districts, smithy, below) | 45293 | 13524 | 97.6 | 5.3 | 2.8 | 8 | 0 | 595 | 944 | bake: mem 1507 disk 4086 built 3; cache 377 meshes 765 MB |
| idle 240 frames, after the soak | 530 | 240 | 3.8 | 2.4 | 2.2 | 0 | 0 | 595 | 944 |  |

VoxBake: { "jobs": 5732, "mem_hits": 1507, "disk_hits": 4086, "built": 3, "build_ms": 7353, "load_ms": 28842, "evicted": 3712, "skipped": 25, "waited": 0 }
