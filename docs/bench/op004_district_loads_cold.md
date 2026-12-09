# District load times, no cache

Produced by `tools/perf_districts.gd` with `--cold`. Headless (dummy renderer, so mesh upload runs on the main thread a few ms per frame), 4 CPU cores; relative numbers. Seconds. *View*: the district's structure stands (ground, buildings, landmarks) and the fade can lift (it waits at most 0.6 s more for the townsfolk and small details). *All stages*: close-up detail included. *Wall*: the whole call, including freeing the previous district.

| District | From | View | All stages | Wall |
|---|---|---|---|---|
| Market Cross | no cache (voxelised) | 5.75 | 20.44 | 20.44 |
| Lantern Row | no cache (voxelised) | 5.88 | 19.96 | 19.96 |
| The Harbour | no cache (voxelised) | 4.52 | 15.56 | 15.56 |
| Ironhand Lane | no cache (voxelised) | 3.82 | 13.97 | 13.98 |

VoxBake: { "jobs": 1683, "mem_hits": 0, "disk_hits": 0, "built": 1619, "build_ms": 313345, "load_ms": 85786, "evicted": 0, "skipped": 0, "waited": 0 }
