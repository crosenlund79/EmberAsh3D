# District load times

Produced by `tools/perf_districts.gd`. Headless (dummy renderer, so mesh upload runs on the main thread a few ms per frame), 4 CPU cores; relative numbers. Seconds. *View*: the district's structure stands (ground, buildings, landmarks) and the fade can lift (it waits at most 0.6 s more for the townsfolk and small details). *All stages*: close-up detail included. *Wall*: the whole call, including freeing the previous district.

| District | From | View | All stages | Wall |
|---|---|---|---|---|
| Market Cross | disk cache | 0.23 | 0.88 | 0.88 |
| Market Cross | memory (return visit) | 0.01 | 0.02 | 0.04 |
| Lantern Row | disk cache | 0.21 | 0.81 | 0.81 |
| Lantern Row | memory (return visit) | 0.01 | 0.02 | 0.03 |
| The Harbour | disk cache | 0.36 | 0.88 | 0.88 |
| The Harbour | memory (return visit) | 0.01 | 0.03 | 0.04 |
| Ironhand Lane | disk cache | 0.17 | 0.57 | 0.57 |
| Ironhand Lane | memory (return visit) | 0.01 | 0.03 | 0.04 |

VoxBake: { "jobs": 2823, "mem_hits": 642, "disk_hits": 2111, "built": 0, "build_ms": 0, "load_ms": 7410, "evicted": 0, "skipped": 0, "waited": 0 }
