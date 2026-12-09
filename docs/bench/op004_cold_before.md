# Main-thread frame times: before, cold (no disk cache)

Produced by `tools/perf_town.gd` (`godot --headless --path . -s tools/perf_town.gd -- --out=docs/bench/op004_cold_before.md --cold --only-start`). Headless: the renderer is a dummy, so a frame is the main thread's own work only (scripts, scene tree, disk loading, mesh creation), no GPU. 4 CPU cores. Frame times in ms. The idle sleep between frames is switched off, so the median frame is the steady per-frame work. Static memory under the dummy renderer includes mesh data that a GPU renderer keeps in video memory, so use it for trends only.

| Scenario | Duration ms | Frames | Max frame | p95 | Median | Frames > 50 ms | > 100 ms | Nodes | Static mem MB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| start-up to first view | 72562 | 3695530 | 1278.7 | 0.0 | 0.0 | 6 | 6 | 900 | 979 | bake: mem 0 disk 0 built 1244 |
| start-up, rest of loading | 43 | 10 | 20.9 | 20.9 | 2.2 | 0 | 0 | 900 | 937 | bake: mem 0 disk 0 built 1244 |

VoxBake: { "jobs": 1257, "mem_hits": 0, "disk_hits": 0, "built": 1244, "build_ms": 69823, "load_ms": 1756 }
