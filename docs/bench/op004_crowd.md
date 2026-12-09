# Population sizes: main-thread frame time

Produced by `tools/perf_crowd.gd` (`--crowd=N`: N times the demo walkers on every route; the people indoors and below ground stay as they are). Headless (dummy renderer), 4 CPU cores; frame times in ms, relative only. People drawn: the most at once over the measured frames (rig = close detail, flipbook = distant).

| Crowd | People simulated | View | Drawn, rig | Drawn, flipbook | Median | p95 | Max |
|---|---|---|---|---|---|---|---|
| 1 | 109 | Market Cross overview, day | 0 | 18 | 2.3 | 2.4 | 3.1 |
| 1 | 109 | Market Cross street level, day | 11 | 7 | 2.4 | 2.6 | 3.3 |
| 1 | 109 | Market Cross street level, night | 11 | 7 | 2.5 | 2.6 | 3.3 |
| 2 | 145 | Market Cross overview, day | 0 | 27 | 3.3 | 4.7 | 5.8 |
| 2 | 145 | Market Cross street level, day | 18 | 9 | 3.5 | 3.6 | 5.0 |
| 2 | 145 | Market Cross street level, night | 19 | 9 | 3.6 | 3.7 | 4.8 |
| 4 | 198 | Market Cross overview, day | 0 | 45 | 4.8 | 5.4 | 5.7 |
| 4 | 198 | Market Cross street level, day | 33 | 13 | 5.3 | 6.8 | 8.8 |
| 4 | 198 | Market Cross street level, night | 33 | 12 | 5.4 | 6.9 | 8.6 |
| 8 | 312 | Market Cross overview, day | 0 | 93 | 8.1 | 8.4 | 9.2 |
| 8 | 312 | Market Cross street level, day | 69 | 21 | 8.8 | 9.5 | 11.2 |
| 8 | 312 | Market Cross street level, night | 68 | 20 | 8.8 | 9.3 | 9.8 |
