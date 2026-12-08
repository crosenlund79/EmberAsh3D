# Documentation index

Authority runs from top to bottom. When two documents disagree, the one higher in this list wins.

| Document | Kind | Status |
|---|---|---|
| [`GAME_DESIGN.md`](GAME_DESIGN.md) | **Design authority**: the Game Design Constitution | v0.1, adopted 2026-12-08. Changes need the owner's approval, a version increment and a decision-history row. |
| [`../CLAUDE.md`](../CLAUDE.md) | Development rules | Mandatory for every session |
| [`IMPLEMENTATION_STATUS.md`](IMPLEMENTATION_STATUS.md) | What exists and how it was verified | Current. Update it at every milestone. |
| [`ROADMAP.md`](ROADMAP.md) | Proposed sequencing and backlog | Proposals only; nothing in it is authorized |
| [`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md) | Review of contradictions and reuse between the constitution, the pilots and the legacy game | Review of 2026-12-08, evidence rather than authority |
| [`PILOT_002.md`](PILOT_002.md) and [`bench/`](bench/) | Voxel village pilot: rendering rules, LOD and performance measurements | Pilot record. Its technical findings are current. Its village content is placeholder. |
| [`ASSESSMENT.md`](ASSESSMENT.md) | Pilot 001: stylized 3D versus voxel | **Historical.** The recommendation is partly superseded (voxel was selected). |
| [`ASSET_LICENSING.md`](ASSET_LICENSING.md) | Asset sources and licences | Current. There are no third-party art assets. |

## Superseded design directions

- **The legacy canonical vision** (DNDBlacksmith `docs/EMBER_ASH_CANONICAL_VISION.md`, baseline 1.2) is superseded as Ember & Ash's design authority wherever it conflicts with the constitution. The main conflicts are:
  - the heroic and neutral premise;
  - the two-civilization conflict;
  - the human retired-adventurer smith.

  Its compatible parts (item identity, crafting depth, the economy with real payers, living adventurers) remain useful reference. That repository is read-only and was not changed. See [`DESIGN_RECONCILIATION.md`](DESIGN_RECONCILIATION.md) §2.2.
- **Stylized 3D (Pilot 001 Direction A)** is no longer a candidate direction.
