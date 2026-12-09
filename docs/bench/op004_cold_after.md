# Main-thread frame times: Operation 004, cold (no disk cache)

Produced by `tools/perf_town.gd` (`godot --headless --path . -s tools/perf_town.gd -- --out=docs/bench/op004_cold_after.md`). Headless: the renderer is a dummy, so a frame is the main thread's own work only (scripts, scene tree, disk loading, mesh creation), no GPU. 4 CPU cores. Frame times in ms. The idle sleep between frames is switched off, so the median frame is the steady per-frame work. Static memory under the dummy renderer includes mesh data that a GPU renderer keeps in video memory, so use it for trends only.

| Scenario | Duration ms | Frames | Max frame | p95 | Median | Frames > 50 ms | > 100 ms | Nodes | Static mem MB | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| start-up to first view | 6262 | 147960 | 146.5 | 0.0 | 0.0 | 2 | 2 | 223 | 148 | bake: mem 0 disk 0 built 33; cache 33 meshes 60 MB |
| start-up, rest of loading | 13811 | 3275 | 66.6 | 8.2 | 3.2 | 1 | 0 | 595 | 338 | bake: mem 0 disk 0 built 1095; cache 1095 meshes 291 MB |

VoxBake: { "jobs": 1103, "mem_hits": 0, "disk_hits": 0, "built": 1095, "build_ms": 69035, "load_ms": 19101, "evicted": 0, "skipped": 0, "waited": 0 }
