# Operation 004 measurements (software renderer)

Renderer: llvmpipe (LLVM 20.1.2, 256 bits) / Unknown. Resolution (1280.0, 720.0). 30 frames per view.

| View | Triangles (M) | Draw calls | Frame ms (mean) | Frame ms (p95) | People rig | People flipbook | People not drawn | Static mem MB | Video mem MB |
|---|---|---|---|---|---|---|---|---|---|
| ironhand overview, day | 2.51 | 147 | 1538.0 | 1644.2 | 0 | 9 | 100 | 149 | 604 |
| market overview, day | 3.54 | 175 | 2037.9 | 2321.3 | 0 | 18 | 91 | 151 | 918 |
| lantern overview, day | 3.83 | 145 | 2128.6 | 2207.3 | 0 | 7 | 102 | 152 | 1150 |
| harbour overview, day | 3.00 | 174 | 1793.1 | 1910.6 | 0 | 15 | 94 | 153 | 1140 |
| harbour street level, day | 3.91 | 223 | 1593.8 | 1710.4 | 4 | 10 | 95 | 153 | 1140 |
| lantern overview, night | 3.84 | 149 | 1941.7 | 2058.2 | 0 | 8 | 101 | 153 | 1140 |
| lantern street level, night | 3.86 | 325 | 1647.4 | 1703.0 | 6 | 3 | 100 | 154 | 1140 |
| inn taproom open, night | 6.41 | 488 | 1866.4 | 1936.9 | 13 | 2 | 94 | 156 | 1180 |
| inn guest rooms (floor 2), night | 4.88 | 155 | 2140.3 | 2207.2 | 8 | 3 | 98 | 155 | 1179 |
| smithy open, day | 4.54 | 441 | 1675.6 | 1706.9 | 7 | 3 | 99 | 156 | 1180 |
| Underforge overview | 4.04 | 339 | 1688.3 | 1761.7 | 8 | 0 | 101 | 156 | 1182 |
| Underforge furnace close | 2.96 | 145 | 892.0 | 926.9 | 8 | 0 | 101 | 156 | 1182 |
| ironhand overview, day, after the tour | 2.50 | 140 | 1368.3 | 1415.0 | 0 | 7 | 102 | 155 | 1182 |

VoxBake: { "jobs": 2304, "mem_hits": 580, "disk_hits": 1692, "built": 0, "build_ms": 0, "load_ms": 38979, "evicted": 1366, "skipped": 0, "waited": 1 }
